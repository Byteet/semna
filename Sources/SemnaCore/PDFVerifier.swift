import Foundation

public struct SignatureReport: Identifiable, Hashable, Sendable {
    public enum Integrity: Hashable, Sendable { case intact, altered, unreadable(String) }
    public enum Trust: Hashable, Sendable { case trusted, untrusted(String), unknown }

    public let id = UUID()
    public let fieldName: String
    public var integrity: Integrity
    public var trust: Trust
    public var signer: Certificate?
    public var signedAt: Date?
    public var timestampedAt: Date?
    public var timestampValid: Bool?
    public var coversWholeFile: Bool
    public var format: String
    public var reason: String?
    public var location: String?
    public var referencedFiles: [String] = []
    /// The document holds long-term validation data, the usual reason bytes follow a signature in MoldSign's files.
    public var hasValidationData = false
    public var validationOCSPs = 0
    public var validationCRLs = 0
    public var validationCertificates = 0
    /// In a signature file: the position among the top-level signatures.
    public var signatureIndex: Int?
    /// When this is a counter-signature, the position of the signature it signs.
    public var counterSignatureOf: Int?
    /// Other people have counter-signed this signature.
    public var hasCounterSignatures = false
    /// Name of the algorithm that made the signature, when it could be read.
    public var algorithmName: String?
    /// Bytes of the document as it was signed, when later revisions followed. nil if it covers the whole file.
    public var signedRevisionLength: Int?

    public init(fieldName: String, integrity: Integrity, trust: Trust, signer: Certificate? = nil, signedAt: Date? = nil,
                timestampedAt: Date? = nil, timestampValid: Bool? = nil, coversWholeFile: Bool = true, format: String, reason: String? = nil, location: String? = nil) {
        self.fieldName = fieldName; self.integrity = integrity; self.trust = trust; self.signer = signer; self.signedAt = signedAt
        self.timestampedAt = timestampedAt; self.timestampValid = timestampValid; self.coversWholeFile = coversWholeFile
        self.format = format; self.reason = reason; self.location = location
    }

    public var isValid: Bool {
        if case .intact = integrity, case .trusted = trust, timestampValid != false { return true }
        return false
    }
}

public enum PDFVerifier {
    public static func verify(_ data: Data, trust store: TrustStore = .moldova, checkRevocation: Bool = false) throws -> [SignatureReport] {
        let file = try PDFFile(data: data)
        let fields = try file.signatureFields()
        var reports: [SignatureReport] = []
        for field in fields {
            let name = field["T"]?.stringBytes.map { text($0) } ?? "Signature"
            guard let v = try file.resolve(field["V"])?.dictValue else { continue }
            let filter = v["SubFilter"]?.nameValue ?? "unknown"
            var report = SignatureReport(fieldName: name, integrity: .unreadable("no data"), trust: .unknown, format: filter)
            report.reason = v["Reason"]?.stringBytes.map { text($0) }
            report.location = v["Location"]?.stringBytes.map { text($0) }
            if let dss = try? file.resolve(try file.catalog().dict["DSS"])?.dictValue {
                report.hasValidationData = true
                report.validationOCSPs = (try? file.resolve(dss["OCSPs"])?.arrayValue?.count) ?? 0
                report.validationCRLs = (try? file.resolve(dss["CRLs"])?.arrayValue?.count) ?? 0
                report.validationCertificates = (try? file.resolve(dss["Certs"])?.arrayValue?.count) ?? 0
            }
            do {
                try check(v, filter: filter, data: data, store: store, revocation: checkRevocation, report: &report)
            } catch {
                report.integrity = .unreadable((error as? LocalizedError)?.errorDescription ?? "\(error)")
            }
            reports.append(report)
        }
        return reports
    }

    private static func check(_ v: PDFDict, filter: String, data: Data, store: TrustStore, revocation: Bool, report: inout SignatureReport) throws {
        guard let ranges = v["ByteRange"]?.arrayValue?.compactMap(\.intValue), ranges.count == 4,
              let contents = v["Contents"]?.stringBytes else {
            throw SemnaError.signatureMalformed("missing ByteRange")
        }
        let (a, b, c, d) = (ranges[0], ranges[1], ranges[2], ranges[3])
        // Written so that no sum can overflow: c + d with values near Int.max used to trap.
        guard a == 0, b > 0, c > b, d >= 0, c <= data.count, d <= data.count - c else { throw SemnaError.signatureMalformed("invalid ByteRange") }
        // The excluded gap must be exactly the hex string, otherwise signed bytes could be hidden from the check.
        let gap = data[(data.startIndex + b)..<(data.startIndex + c)]
        guard gap.first == UInt8(ascii: "<"), gap.last == UInt8(ascii: ">"),
              gap.dropFirst().dropLast().allSatisfy({ isHex($0) }) else {
            throw SemnaError.signatureMalformed("ByteRange gap is not the signature value")
        }
        report.coversWholeFile = c + d == data.count
        report.signedRevisionLength = c + d == data.count ? nil : c + d
        guard let der = decodeHexString(contents) else { throw SemnaError.signatureMalformed("bad Contents") }
        let parsed = try CMS.parseSignedData(trimmedDER(der))
        report.signer = parsed.signer
        report.algorithmName = parsed.signatureAlgorithm?.name
        report.signedAt = parseDate(v["M"]?.stringBytes)
        var signed = Data(data[data.startIndex..<(data.startIndex + b)])
        signed.append(data[(data.startIndex + c)..<(data.startIndex + c + d)])
        let ok = CMS.verify(parsed) { $0.hash(signed) }
        report.integrity = ok ? .intact : .altered
        var evaluationDate = report.signedAt ?? parsed.signingTime ?? Date()
        if let token = parsed.timestampToken {
            let t = Timestamp.evaluate(token, covers: parsed.signature, store: store, checkRevocation: revocation)
            report.timestampValid = t.valid
            report.timestampedAt = t.time
            if t.valid, let time = t.time { evaluationDate = time }
        }
        switch store.evaluate(parsed.signer, at: evaluationDate, intermediates: parsed.certificates, checkRevocation: revocation) {
        case .trusted: report.trust = .trusted
        case .untrusted(let why): report.trust = .untrusted(why)
        }
    }

    private static func isHex(_ c: UInt8) -> Bool {
        (48...57).contains(c) || (65...70).contains(c) || (97...102).contains(c) || PDFLexer.isSpace(c)
    }

    static func decodeHexString(_ raw: Data) -> Data? {
        guard raw.first == UInt8(ascii: "<") else { return nil }
        var out = Data()
        var hi: UInt8?
        for c in raw.dropFirst().dropLast() {
            if PDFLexer.isSpace(c) { continue }
            let v: UInt8
            switch c {
            case 48...57: v = c - 48
            case 65...70: v = c - 55
            case 97...102: v = c - 87
            default: return nil
            }
            if let h = hi { out.append(h << 4 | v); hi = nil } else { hi = v }
        }
        return out
    }

    /// /Contents is zero padded to its reserved size. Cut at the end of the outer element.
    static func trimmedDER(_ d: Data) -> Data {
        let b = [UInt8](d.prefix(6))
        guard b.count >= 2, b[0] == 0x30 else { return d }
        if b[1] < 0x80 { return d.prefix(2 + Int(b[1])) }
        if b[1] == 0x80 { return d }
        let n = Int(b[1] & 0x7F)
        guard n <= 4, b.count >= 2 + n else { return d }
        var len = 0
        for i in 0..<n { len = len << 8 | Int(b[2 + i]) }
        return d.prefix(2 + n + len)
    }

    private static func text(_ raw: Data) -> String {
        var bytes: Data
        if raw.first == UInt8(ascii: "<") {
            bytes = decodeHexString(raw) ?? Data()
        } else {
            bytes = Data()
            var iterator = raw.dropFirst().dropLast().makeIterator()
            while let c = iterator.next() {
                if c == UInt8(ascii: "\\"), let n = iterator.next() {
                    switch n {
                    case UInt8(ascii: "n"): bytes.append(10)
                    case UInt8(ascii: "r"): bytes.append(13)
                    case UInt8(ascii: "t"): bytes.append(9)
                    default: bytes.append(n)
                    }
                } else { bytes.append(c) }
            }
        }
        if bytes.starts(with: [0xFE, 0xFF]) { return String(data: bytes.dropFirst(2), encoding: .utf16BigEndian) ?? "" }
        return String(data: bytes, encoding: .utf8) ?? String(data: bytes, encoding: .isoLatin1) ?? ""
    }

    private static func parseDate(_ raw: Data?) -> Date? {
        guard let raw else { return nil }
        var s = text(raw)
        if s.hasPrefix("D:") { s.removeFirst(2) }
        guard s.count >= 14 else { return nil }
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyyMMddHHmmss"
        f.timeZone = TimeZone(identifier: "UTC")
        guard var date = f.date(from: String(s.prefix(14))) else { return nil }
        let tz = s.dropFirst(14)
        if let sign = tz.first, sign == "+" || sign == "-" {
            let digits = tz.dropFirst().filter(\.isNumber)
            let hours = Int(digits.prefix(2)) ?? 0, mins = Int(digits.dropFirst(2).prefix(2)) ?? 0
            let offset = TimeInterval(hours * 3600 + mins * 60)
            date = sign == "+" ? date - offset : date + offset
        }
        return date
    }
}
