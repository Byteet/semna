import CoreGraphics
import Foundation
import SemnaCore

public enum SignFormat: String, CaseIterable, Sendable {
    case pades, xades, cades
}

/// Everything a signature needs except the token. Checked in full before anyone is asked for a PIN.
public struct SignRequest {
    public var inputName: String
    public var inputData: Data
    public var format: SignFormat
    /// nil signs without a timestamp.
    public var timestampServer: String?
    /// PAdES: add long-term validation data (PAdES-LT).
    public var longTerm = false
    /// XAdES: add complete certificate and revocation references (XAdES-C).
    public var completeReferences = false
    /// XAdES: carry the file inside the signature. CAdES: an attached .p7m.
    public var enveloping = false
    /// PAdES: a visible stamp on `page` (0-based), lower right.
    public var stamp = false
    public var page = 0
    public var reason = ""
    public var location = ""
    public var algorithm: SignatureAlgorithm = .standard

    public init(inputName: String, inputData: Data, format: SignFormat) {
        self.inputName = inputName; self.inputData = inputData; self.format = format
    }
}

public struct SignOutcome {
    public let data: Data
    /// Such as PAdES-T or XAdES-BES.
    public let formatName: String
    /// Set when the result holds less than was asked for, for example no validation data was found.
    public let note: String?
}

public enum Signing {
    /// The format the app picks for a file: a PDF is signed inside, anything else gets an XAdES file.
    public static func defaultFormat(for data: Data) -> SignFormat { Files.isPDF(data) ? .pades : .xades }

    /// The app's suggested names: report-signed.pdf, report.docx.p7s / .p7m, report-signature.xml.
    public static func defaultOutputName(for inputName: String, format: SignFormat, enveloping: Bool) -> String {
        let base = (inputName as NSString).deletingPathExtension
        switch format {
        case .pades: return "\(base)-signed.pdf"
        case .cades: return "\(inputName).\(enveloping ? "p7m" : "p7s")"
        case .xades: return "\(base)-signature.xml"
        }
    }

    /// Refuses impossible combinations and unreadable PDFs before any token work.
    public static func validate(_ r: SignRequest) throws {
        if r.longTerm, r.format != .pades { throw CLIError.usage("--ltv applies to PAdES (PDF) signatures only.") }
        if r.completeReferences, r.format != .xades { throw CLIError.usage("--xades-c applies to XAdES signatures only.") }
        if r.longTerm || r.completeReferences, r.timestampServer == nil {
            throw CLIError.usage("Long-term data needs a timestamp. Remove --no-timestamp, or drop --ltv / --xades-c.")
        }
        if r.enveloping, r.format == .pades { throw CLIError.usage("--enveloping applies to XAdES and CAdES. A PDF signature is always inside the PDF.") }
        if r.stamp, r.format != .pades { throw CLIError.usage("--stamp applies to PAdES (PDF) signatures only.") }
        if r.format == .pades {
            guard Files.isPDF(r.inputData) else { throw CLIError.usage("\(r.inputName) is not a PDF. Use --format xades or cades.") }
            do {
                let file = try PDFFile(data: r.inputData)
                _ = try file.page(at: r.stamp ? r.page : 0)
            } catch let e as SemnaError {
                if case .pdfMalformed(let why) = e, why.hasSuffix("not found") { throw CLIError.usage("The PDF has no page \(r.page + 1).") }
                throw CLIError.from(e)
            }
        }
        if let server = r.timestampServer {
            guard let url = URL(string: server), let scheme = url.scheme?.lowercased(), ["http", "https"].contains(scheme), url.host != nil else {
                throw CLIError.usage("The timestamp server must be an http or https address: \(server)")
            }
        }
    }

    public static func stampContent(for certificate: Certificate, reason: String, location: String, date: Date = Date()) -> StampContent {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy.MM.dd HH:mm z"
        return StampContent(
            title: "Digitally signed by",
            signerName: certificate.displayName,
            dateLine: f.string(from: date),
            detailLine: [reason, location].filter { !$0.isEmpty }.joined(separator: ", "),
            issuerLine: "Certificate: \(certificate.issuer.commonName ?? certificate.issuer.rfc2253)")
    }

    /// Signs with SemnaCore, exactly as the app's Sign screen does.
    public static func sign(_ r: SignRequest, signer: TokenSigner, store: TrustStore) throws -> SignOutcome {
        try validate(r)
        let chain = store.chain(for: signer.certificate)
        var stamper: ((Data) throws -> Data)?
        if let tsa = r.timestampServer {
            stamper = { try Timestamp.fetch(digest: HashAlgorithm.sha256.hash($0), server: tsa, trust: store) }
        }
        switch r.format {
        case .pades:
            var o = PDFSignOptions(reason: r.reason, location: r.location)
            o.algorithm = r.algorithm
            o.timestampServer = r.timestampServer
            o.timestampTrust = store
            if r.timestampServer != nil, r.longTerm { o.longTerm = RevocationCollector(store: store) }
            if r.stamp {
                let box = try PDFFile(data: r.inputData).page(at: r.page).mediaBox
                guard box.count == 4 else { throw SemnaError.pdfMalformed("page size") }
                let size = PDFSigner.stampSize
                o.pageIndex = r.page
                o.rect = CGRect(x: max(box[2] - size.width - 36, box[0]), y: box[1] + 36, width: size.width, height: size.height)
                o.stamp = stampContent(for: signer.certificate, reason: r.reason, location: r.location)
            }
            let out = try PDFSigner.sign(r.inputData, signer: signer, chain: chain, options: o)
            let hasData = PDFVerifier.hasValidationData(out)
            let name = r.timestampServer == nil ? "PAdES-B" : (hasData ? "PAdES-LT" : "PAdES-T")
            let note = r.longTerm && !hasData ? "No long-term validation data could be added; the signature is PAdES-T." : nil
            return SignOutcome(data: out, formatName: name, note: note)
        case .cades:
            let out = try CAdES.sign(r.inputData, packaging: r.enveloping ? .attached : .detached, signer: signer, chain: chain,
                                     algorithm: r.algorithm, timestamp: stamper)
            return SignOutcome(data: out, formatName: stamper == nil ? "CAdES-BES" : "CAdES-T", note: nil)
        case .xades:
            let out = try XAdES.sign(
                files: [XAdESFile(name: r.inputName, data: r.inputData)], packaging: r.enveloping ? .embedded : .detached, signer: signer,
                algorithm: r.algorithm, timestamp: stamper,
                validation: r.timestampServer != nil && r.completeReferences ? RevocationCollector(store: store) : nil)
            let name = stamper == nil ? "XAdES-BES" : (r.completeReferences ? "XAdES-C" : "XAdES-T")
            return SignOutcome(data: out, formatName: name, note: nil)
        }
    }

    /// The algorithm chosen in the app's Settings when this token supports it, otherwise RSA SHA-256.
    public static func algorithm(preferred name: String?, supportsPSS: Bool) -> SignatureAlgorithm {
        SignatureAlgorithm.available(pss: supportsPSS).first { $0.name == name } ?? .standard
    }
}
