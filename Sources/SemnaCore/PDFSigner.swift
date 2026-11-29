import CoreGraphics
import Foundation

public struct PDFSignOptions {
    public var pageIndex = 0
    /// Rectangle in PDF user space. nil makes the signature invisible.
    public var rect: CGRect?
    public var stamp: StampContent?
    public var reason: String
    public var location: String
    public var timestampServer: String?
    public var signingDate = Date()
    public var algorithm: SignatureAlgorithm = .standard
    /// Adds long-term validation data after signing, as MoldSign does for PAdES-T.
    public var longTerm: RevocationCollector?
    /// The authorities accepted when a timestamp arrives.
    public var timestampTrust: TrustStore = .moldova
    /// Told as each stage starts. See `SigningStep`.
    public var progress: SigningProgress?

    public init(reason: String, location: String, rect: CGRect? = nil, stamp: StampContent? = nil, pageIndex: Int = 0, timestampServer: String? = nil) {
        self.reason = reason; self.location = location; self.rect = rect; self.stamp = stamp; self.pageIndex = pageIndex
        self.timestampServer = timestampServer
    }
}

/// PAdES (ETSI.CAdES.detached) by incremental update, so earlier revisions and signatures stay untouched.
public enum PDFSigner {
    /// iText's size for MoldSign's stamp, kept so the visual footprint matches.
    public static let stampSize = CGSize(width: 196, height: 56)

    public static func sign(
        _ input: Data, signer: TokenSigner, chain: [Certificate], options: PDFSignOptions,
        timestamp: ((Data) throws -> Data)? = nil
    ) throws -> Data {
        let file = try PDFFile(data: input)
        let cat = try file.catalog()
        if let perms = try file.resolve(cat.dict["Perms"])?.dictValue, perms["DocMDP"] != nil {
            throw SemnaError.pdfCertified
        }
        let page = try file.page(at: options.pageIndex)

        var nextNumber = file.size
        func allocate() -> Int { defer { nextNumber += 1 }; return nextNumber }
        var written: [(number: Int, gen: Int, offset: Int)] = []
        var out = input
        if out.last != 10 { out.append(10) }

        func append(_ number: Int, gen: Int = 0, _ body: (inout Data) throws -> Void) rethrows {
            written.append((number, gen, out.count))
            out.append(contentsOf: "\(number) \(gen) obj\n".utf8)
            try body(&out)
            out.append(contentsOf: "\nendobj\n".utf8)
        }
        func generation(_ n: Int) -> Int {
            if case .offset(_, let g)? = file.entries[n] { return g }
            return 0
        }
        func appendStream(_ number: Int, dict: PDFDict, content: Data) {
            var d = dict
            d["Length"] = .number("\(content.count)")
            append(number) { o in
                d.serialize(into: &o)
                o.append(contentsOf: "\nstream\n".utf8)
                o.append(content)
                o.append(contentsOf: "\nendstream".utf8)
            }
        }

        // Appearance.
        var appearanceRef: Int?
        if let rect = options.rect, let stamp = options.stamp {
            // The rectangle can come from a website's page size. Non-finite, empty or absurd sizes made the
            // rasteriser trap (Int(inf)), loop forever fitting text, or try to allocate gigabytes.
            guard Self.isUsableStampRect(rect) else { throw SemnaError.pdfMalformed("the signature box has an impossible size") }
            let image = try StampRenderer.renderRaster(stamp, size: rect.size)
            let imageNumber = allocate(), maskNumber = allocate(), formNumber = allocate()
            let common: [(String, PDFObject)] = [
                ("Type", .name("XObject")), ("Subtype", .name("Image")),
                ("Width", .number("\(image.width)")), ("Height", .number("\(image.height)")),
                ("BitsPerComponent", .number("8")), ("Filter", .name("FlateDecode")),
            ]
            appendStream(maskNumber, dict: PDFDict(common + [("ColorSpace", .name("DeviceGray"))]), content: try Flate.deflate(image.alpha))
            appendStream(imageNumber, dict: PDFDict(common + [("ColorSpace", .name("DeviceRGB")), ("SMask", .ref(maskNumber, 0))]), content: try Flate.deflate(image.rgb))
            let w = formatReal(rect.width), h = formatReal(rect.height)
            let content = Data("q \(w) 0 0 \(h) 0 0 cm /Im0 Do Q".utf8)
            appendStream(formNumber, dict: PDFDict([
                ("Type", .name("XObject")), ("Subtype", .name("Form")),
                ("BBox", .array([.number("0"), .number("0"), .number(w), .number(h)])),
                ("Resources", .dict(PDFDict([("XObject", .dict(PDFDict([("Im0", .ref(imageNumber, 0))])))]))),
            ]), content: content)
            appearanceRef = formNumber
        }

        // Signature dictionary, with fixed-width placeholders patched after hashing.
        let cmsCapacity = 8192 + ([signer.certificate] + chain).reduce(0) { $0 + $1.der.count } + (options.timestampServer != nil || timestamp != nil ? 8192 : 0)
        let sigNumber = allocate()
        let placeholderRange = String(repeating: " ", count: 40)
        var contentsStart = 0, contentsEnd = 0, rangeStart = 0
        written.append((sigNumber, 0, out.count))
        out.append(contentsOf: "\(sigNumber) 0 obj\n<</Type /Sig /Filter /Adobe.PPKLite /SubFilter /ETSI.CAdES.detached".utf8)
        out.append(contentsOf: " /M \(pdfDate(options.signingDate))".utf8)
        out.append(contentsOf: " /Name \(pdfText(signer.certificate.displayName))".utf8)
        if !options.reason.isEmpty { out.append(contentsOf: " /Reason \(pdfText(options.reason))".utf8) }
        if !options.location.isEmpty { out.append(contentsOf: " /Location \(pdfText(options.location))".utf8) }
        out.append(contentsOf: " /ByteRange [".utf8)
        rangeStart = out.count
        out.append(contentsOf: placeholderRange.utf8)
        out.append(contentsOf: "] /Contents ".utf8)
        contentsStart = out.count
        out.append(UInt8(ascii: "<"))
        out.append(Data(repeating: UInt8(ascii: "0"), count: cmsCapacity * 2))
        out.append(UInt8(ascii: ">"))
        contentsEnd = out.count
        out.append(contentsOf: ">>\nendobj\n".utf8)

        // Widget and field, merged as PDF allows for a single-kid field.
        let existingNames = try fieldNames(file)
        var suffix = 1
        while existingNames.contains("Signature\(suffix)") { suffix += 1 }
        let widgetNumber = allocate()
        let rect = options.rect ?? .zero
        var widget = PDFDict([
            ("Type", .name("Annot")), ("Subtype", .name("Widget")), ("FT", .name("Sig")),
            ("T", .string(Data("(Signature\(suffix))".utf8))), ("V", .ref(sigNumber, 0)),
            ("F", .number("132")), ("P", .ref(page.objectNumber, generation(page.objectNumber))),
            ("Rect", .array([rect.minX, rect.minY, rect.maxX, rect.maxY].map { .number(formatReal($0)) })),
        ])
        if let appearanceRef {
            widget["AP"] = .dict(PDFDict([("N", .ref(appearanceRef, 0))]))
        }
        append(widgetNumber) { widget.serialize(into: &$0) }
        let widgetRef = PDFObject.ref(widgetNumber, 0)

        // Page annotations.
        var pageDict = page.dict
        if let (n, g) = pageDict["Annots"]?.refValue {
            let annots = try file.object(n)?.arrayValue ?? []
            append(n, gen: g) { PDFObject.array(annots + [widgetRef]).serialize(into: &$0) }
        } else {
            let annots = pageDict["Annots"]?.arrayValue ?? []
            pageDict["Annots"] = .array(annots + [widgetRef])
            append(page.objectNumber, gen: generation(page.objectNumber)) { pageDict.serialize(into: &$0) }
        }

        // AcroForm, keeping existing fields and appending ours.
        var catalog = cat.dict
        var rewriteCatalog = false
        func updatedForm(_ form: PDFDict) throws -> PDFDict {
            var f = form
            f["SigFlags"] = .number("3")
            if let (n, g) = f["Fields"]?.refValue {
                let fields = try file.object(n)?.arrayValue ?? []
                append(n, gen: g) { PDFObject.array(fields + [widgetRef]).serialize(into: &$0) }
            } else {
                f["Fields"] = .array((f["Fields"]?.arrayValue ?? []) + [widgetRef])
            }
            return f
        }
        if let (n, g) = catalog["AcroForm"]?.refValue, let form = try file.object(n)?.dictValue {
            let updated = try updatedForm(form)
            append(n, gen: g) { updated.serialize(into: &$0) }
        } else {
            catalog["AcroForm"] = .dict(try updatedForm(catalog["AcroForm"]?.dictValue ?? PDFDict()))
            rewriteCatalog = true
        }
        if rewriteCatalog {
            append(cat.ref, gen: generation(cat.ref)) { catalog.serialize(into: &$0) }
        }

        writeCrossReference(to: &out, file: file, written: &written, nextNumber: &nextNumber)

        // Patch ByteRange, hash everything except /Contents, sign, splice.
        let range = "0 \(contentsStart) \(contentsEnd) \(out.count - contentsEnd)"
        guard range.count <= placeholderRange.count else { throw SemnaError.pdfMalformed("file too large to sign") }
        out.replaceSubrange(rangeStart..<(rangeStart + placeholderRange.count), with: Data(range.padding(toLength: placeholderRange.count, withPad: " ", startingAt: 0).utf8))
        var signedBytes = Data(out[0..<contentsStart])
        signedBytes.append(out[contentsEnd...])
        let digest = options.algorithm.hash.hash(signedBytes)
        var stamper = timestamp
        if stamper == nil, let server = options.timestampServer {
            let trust = options.timestampTrust
            stamper = { signature in
                try Timestamp.fetch(digest: HashAlgorithm.sha256.hash(signature), server: server, trust: trust)
            }
        }
        let cms = try CMS.signDetached(digest: digest, signer: signer, chain: chain, algorithm: options.algorithm, timestamp: stamper, progress: options.progress)
        guard cms.count <= cmsCapacity else { throw SemnaError.pdfMalformed("signature larger than reserved space") }
        let hex = Data(cms.hex.utf8)
        out.replaceSubrange((contentsStart + 1)..<(contentsStart + 1 + hex.count), with: hex)
        if let collector = options.longTerm {
            options.progress?(.longTerm)
            return try PDFLongTerm.add(to: out, collector: collector).data
        }
        return out
    }

    /// Ends an incremental update, in the same kind of cross reference the file already uses.
    static func writeCrossReference(to out: inout Data, file: PDFFile, written: inout [(number: Int, gen: Int, offset: Int)], nextNumber: inout Int) {
        let xrefOffset: Int
        var trailerDict = PDFDict([("Root", file.trailer["Root"]!), ("Prev", .number("\(file.startXRef)"))])
        for key in ["Info", "ID"] { if let v = file.trailer[key] { trailerDict[key] = v } }
        if file.usesXRefStream {
            let streamNumber = nextNumber
            nextNumber += 1
            xrefOffset = out.count
            written.append((streamNumber, 0, xrefOffset))
            var body = Data()
            var index: [PDFObject] = []
            for run in runs(written.map(\.number)) {
                index += [.number("\(run.first)"), .number("\(run.count)")]
                for n in run.first..<(run.first + run.count) {
                    let e = written.first { $0.number == n }!
                    body.append(1)
                    for shift in stride(from: 56, through: 0, by: -8) { body.append(UInt8((e.offset >> shift) & 0xFF)) }
                    body.append(UInt8(e.gen >> 8 & 0xFF)); body.append(UInt8(e.gen & 0xFF))
                }
            }
            trailerDict["Type"] = .name("XRef")
            trailerDict["Size"] = .number("\(nextNumber)")
            trailerDict["W"] = .array([.number("1"), .number("8"), .number("2")])
            trailerDict["Index"] = .array(index)
            trailerDict["Length"] = .number("\(body.count)")
            out.append(contentsOf: "\(streamNumber) 0 obj\n".utf8)
            trailerDict.serialize(into: &out)
            out.append(contentsOf: "\nstream\n".utf8)
            out.append(body)
            out.append(contentsOf: "\nendstream\nendobj\n".utf8)
        } else {
            xrefOffset = out.count
            out.append(contentsOf: "xref\n".utf8)
            for run in runs(written.map(\.number)) {
                out.append(contentsOf: "\(run.first) \(run.count)\n".utf8)
                for n in run.first..<(run.first + run.count) {
                    let e = written.first { $0.number == n }!
                    out.append(contentsOf: String(format: "%010d %05d n \n", e.offset, e.gen).utf8)
                }
            }
            trailerDict["Size"] = .number("\(nextNumber)")
            out.append(contentsOf: "trailer\n".utf8)
            trailerDict.serialize(into: &out)
            out.append(10)
        }
        out.append(contentsOf: "startxref\n\(xrefOffset)\n%%EOF\n".utf8)
    }

    private static func fieldNames(_ file: PDFFile) throws -> Set<String> {
        guard let form = try file.resolve(try file.catalog().dict["AcroForm"])?.dictValue,
              let fields = try file.resolve(form["Fields"])?.arrayValue else { return [] }
        var names = Set<String>()
        for f in fields {
            guard let d = try file.resolve(f)?.dictValue, let t = d["T"]?.stringBytes else { continue }
            names.insert(String(decoding: t.dropFirst().dropLast(), as: UTF8.self))
        }
        return names
    }

    private static func runs(_ numbers: [Int]) -> [(first: Int, count: Int)] {
        var out: [(first: Int, count: Int)] = []
        for n in numbers.sorted() {
            if let last = out.last, last.first + last.count == n {
                out[out.count - 1].count += 1
            } else { out.append((n, 1)) }
        }
        return out
    }

    /// Largest stamp edge, in points: PDF's own page size limit (200 inches).
    static let maxStampEdge: CGFloat = 14400

    /// Finite, positive and no larger than a PDF page can be.
    static func isUsableStampRect(_ r: CGRect) -> Bool {
        [r.origin.x, r.origin.y, r.size.width, r.size.height].allSatisfy(\.isFinite)
            && r.width >= 1 && r.height >= 1 && r.width <= maxStampEdge && r.height <= maxStampEdge
    }

    static func formatReal(_ v: CGFloat) -> String {
        var s = String(format: "%.3f", Double(v))
        while s.hasSuffix("0") { s.removeLast() }
        if s.hasSuffix(".") { s.removeLast() }
        return s
    }

    /// PDF date in UTC, for example (D:20261104201500Z).
    static func pdfDate(_ d: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone(identifier: "UTC")
        f.dateFormat = "yyyyMMddHHmmss"
        return "(D:\(f.string(from: d))Z)"
    }

    /// UTF-16BE hex string with BOM, safe for Romanian and Cyrillic text.
    static func pdfText(_ s: String) -> String {
        var bytes = Data([0xFE, 0xFF])
        for unit in s.utf16 { bytes.append(UInt8(unit >> 8)); bytes.append(UInt8(unit & 0xFF)) }
        return "<\(bytes.hex)>"
    }
}
