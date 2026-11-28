import Foundation

/// CAdES signatures for any file, as a standalone .p7s (detached) or .p7m (content inside).
public enum CAdES {
    public enum Packaging: String, CaseIterable, Identifiable, Sendable, Codable {
        case detached, attached
        public var id: String { rawValue }
        public var fileExtension: String { self == .detached ? "p7s" : "p7m" }
    }

    public static func sign(
        _ content: Data, packaging: Packaging, signer: TokenSigner, chain: [Certificate], algorithm: SignatureAlgorithm = .standard,
        signingDate: Date = Date(), timestamp: ((Data) throws -> Data)? = nil, progress: SigningProgress? = nil
    ) throws -> Data {
        try CMS.signDetached(
            digest: algorithm.hash.hash(content), signer: signer, chain: chain, algorithm: algorithm, signingTime: signingDate,
            encapsulate: packaging == .attached ? content : nil, timestamp: timestamp, progress: progress)
    }

    public static func looksLikeSignature(_ data: Data) -> Bool {
        guard data.first == 0x30 else { return false }
        return data.prefix(32).range(of: DER.oid(OID.signedData)) != nil
    }

    /// The content inside an attached signature, so a recipient can get the original file back out.
    public static func extractContent(_ data: Data) throws -> Data? { try CMS.parseSignedData(data).content }

    public static func isDetached(_ data: Data) throws -> Bool { try CMS.parseSignedData(data).content == nil }

    /// `detachedContent` is required when the signature does not carry the file itself.
    public static func verify(_ data: Data, detachedContent: Data?, contentName: String?, trust store: TrustStore = .moldova, checkRevocation: Bool = false) throws -> [SignatureReport] {
        let parsed = try CMS.parseSignedData(data)
        var report = SignatureReport(fieldName: "Signature", integrity: .unreadable("no data"), trust: .unknown, signer: parsed.signer, format: "CAdES-BES")
        report.algorithmName = parsed.signatureAlgorithm?.name
        report.signedAt = parsed.signingTime
        var evaluationDate = parsed.signingTime ?? Date()
        if let token = parsed.timestampToken {
            report.format = "CAdES-T"
            let t = Timestamp.evaluate(token, covers: parsed.signature, store: store, checkRevocation: checkRevocation)
            report.timestampValid = t.valid
            report.timestampedAt = t.time
            if t.valid, let time = t.time { evaluationDate = time }
        }
        switch store.evaluate(parsed.signer, at: evaluationDate, intermediates: parsed.certificates, checkRevocation: checkRevocation) {
        case .trusted: report.trust = .trusted
        case .untrusted(let why): report.trust = .untrusted(why)
        }
        guard let content = parsed.content ?? detachedContent else {
            if let contentName { report.referencedFiles = [contentName] }
            report.integrity = .unreadable(SemnaError.refused("The signed file is needed to check this signature.").errorDescription ?? "")
            return [report]
        }
        report.integrity = CMS.verify(parsed) { $0.hash(content) } ? .intact : .altered
        return [report]
    }
}
