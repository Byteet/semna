import Foundation
import SemnaCore

/// Checks any signed file the app can check, and reduces the result to a single verdict.
public struct VerificationResult {
    public enum Verdict: String, CaseIterable, Sendable {
        /// Every signature is intact, made with a trusted certificate, and any timestamp holds.
        case valid
        /// At least one signature does not match the signed bytes.
        case invalid
        /// Intact, but a certificate or timestamp is not trusted (unknown issuer, expired, revoked...).
        case untrusted
        /// A signature could not be fully checked, usually because the signed file is missing.
        case incomplete
        /// No signature was found.
        case none
    }

    public enum Kind: String, Sendable { case pdf, cades, xades, unsigned }

    public let kind: Kind
    public let reports: [SignatureReport]
    /// For an attached CAdES (.p7m): the signed file is inside and can be extracted.
    public let carriesContent: Bool

    public var verdict: Verdict {
        let statuses = reports.map { Self.status(of: $0).status }
        if statuses.isEmpty { return .none }
        for v in [Verdict.invalid, .incomplete, .untrusted] where statuses.contains(v) { return v }
        return .valid
    }

    public var exitCode: ExitCode { verdict == .valid ? .ok : .invalid }

    /// Status of one signature, the problems that set it, and notes that do not change it.
    public static func status(of r: SignatureReport) -> (status: Verdict, problems: [String], warnings: [String]) {
        var problems: [String] = [], warnings: [String] = []
        var status = Verdict.valid
        switch r.integrity {
        case .altered:
            status = .invalid; problems.append("altered")
        case .unreadable(let why):
            status = .incomplete
            problems.append(why.contains("is needed") ? "signed_file_missing" : "unreadable")
        case .intact: break
        }
        if case .untrusted = r.trust {
            if status == .valid { status = .untrusted }
            problems.append("certificate_not_trusted")
        } else if case .unknown = r.trust, status == .valid {
            status = .incomplete; problems.append("trust_not_checked")
        }
        if r.timestampValid == false {
            if status == .valid { status = .untrusted }
            problems.append("timestamp_not_valid")
        }
        if !r.coversWholeFile { warnings.append(r.hasValidationData ? "changed_after_signing_validation_data" : "changed_after_signing") }
        if r.timestampValid == nil, r.signer?.isExpired == true { warnings.append("certificate_expired_no_timestamp") }
        return (status, problems, warnings)
    }

    /// `personal: false` leaves out signer details a model does not need, such as the IDNP.
    public func json(file: String?, personal: Bool = true, minimal: Bool = false) -> [String: Any] {
        var out: [String: Any] = [
            "ok": true,
            "verdict": verdict.rawValue,
            "valid": verdict == .valid,
            "type": kind.rawValue,
            "signature_count": reports.count,
            "signatures": reports.enumerated().map { signatureJSON($0.offset, $0.element, personal: personal, minimal: minimal) },
        ]
        if let file { out["file"] = file }
        if kind == .cades { out["contains_signed_file"] = carriesContent }
        return out
    }

    private func signatureJSON(_ i: Int, _ r: SignatureReport, personal: Bool, minimal: Bool) -> [String: Any] {
        let s = Self.status(of: r)
        var d: [String: Any] = [
            "index": i + 1,
            "status": s.status.rawValue,
            "problems": s.problems,
            "warnings": s.warnings,
            "format": formatName(r),
            "signed_at": Format.iso(r.signedAt),
            "timestamp": [
                "present": r.timestampValid != nil,
                "valid": r.timestampValid.map { $0 as Any } ?? NSNull(),
                "time": Format.iso(r.timestampedAt),
            ] as [String: Any],
        ]
        if let signer = r.signer {
            if minimal {
                d["signer"] = [
                    "common_name": signer.subject.commonName ?? NSNull(),
                    "organization": signer.subject.organization ?? NSNull(),
                    "issuer": signer.issuer.commonName ?? signer.issuer.rfc2253,
                    "sha256": signer.sha256.hex,
                    "not_after": Format.iso(signer.notAfter),
                ] as [String: Any]
            } else {
                d["signer"] = Format.certificate(signer, personal: personal)
            }
        } else {
            d["signer"] = NSNull()
        }
        if let of = r.counterSignatureOf { d["counter_signature_of"] = of + 1 }
        if minimal { return d }
        d["name"] = r.fieldName
        switch r.integrity {
        case .intact: d["integrity"] = "intact"
        case .altered: d["integrity"] = "altered"
        case .unreadable(let why): d["integrity"] = "unreadable"; d["integrity_detail"] = why
        }
        switch r.trust {
        case .trusted: d["trust"] = "trusted"
        case .untrusted(let why): d["trust"] = "untrusted"; d["trust_detail"] = why
        case .unknown: d["trust"] = "unknown"
        }
        d["algorithm"] = r.algorithmName ?? NSNull()
        d["covers_whole_file"] = r.coversWholeFile
        if let len = r.signedRevisionLength { d["signed_revision_bytes"] = len }
        if !r.referencedFiles.isEmpty { d["referenced_files"] = r.referencedFiles }
        if r.hasValidationData {
            d["validation_data"] = ["ocsp": r.validationOCSPs, "crl": r.validationCRLs, "certificates": r.validationCertificates]
        }
        if r.hasCounterSignatures { d["has_counter_signatures"] = true }
        if let reason = r.reason { d["reason"] = reason }
        if let location = r.location { d["location"] = location }
        return d
    }

    /// The app's names: a PDF signature is PAdES-B, -T or -LT depending on what it carries.
    func formatName(_ r: SignatureReport) -> String {
        guard kind == .pdf, r.format == "ETSI.CAdES.detached" else { return r.format }
        if r.timestampValid == nil { return "PAdES-B" }
        return r.hasValidationData ? "PAdES-LT" : "PAdES-T"
    }
}

public enum Verification {
    /// Supplies the signed file for detached signatures. `named` is the file name the signature refers to;
    /// `explicit` is a file the caller pointed at directly.
    public struct Originals {
        public var explicit: (name: String, data: Data)?
        public var lookup: (String) -> Data?
        public init(explicit: (name: String, data: Data)? = nil, lookup: @escaping (String) -> Data? = { _ in nil }) {
            self.explicit = explicit; self.lookup = lookup
        }
    }

    public static func verify(_ data: Data, fileName: String, originals: Originals, store: TrustStore, checkRevocation: Bool) throws -> VerificationResult {
        if Files.isPDF(data) {
            return VerificationResult(kind: .pdf, reports: try PDFVerifier.verify(data, trust: store, checkRevocation: checkRevocation), carriesContent: false)
        }
        if CAdES.looksLikeSignature(data) {
            let detached = try CAdES.isDetached(data)
            // A detached .p7s usually sits beside the file it covers, under the same name minus the extension.
            let name = (fileName as NSString).deletingPathExtension
            var content: Data?
            if detached { content = originals.explicit?.data ?? originals.lookup(name) }
            let reports = try CAdES.verify(data, detachedContent: content, contentName: name, trust: store, checkRevocation: checkRevocation)
            return VerificationResult(kind: .cades, reports: reports, carriesContent: !detached)
        }
        if XAdES.looksLikeSignature(data) {
            let names = (try? XAdES.externalFiles(in: data)) ?? []
            var files: [String: Data] = [:]
            if let explicit = originals.explicit {
                // One referenced file: whatever the caller pointed at is meant to be it.
                files[names.count == 1 ? names[0] : explicit.name] = explicit.data
            }
            for name in names where files[name] == nil {
                if let d = originals.lookup(name) { files[name] = d }
            }
            return VerificationResult(kind: .xades, reports: try XAdES.verify(data, files: files, trust: store, checkRevocation: checkRevocation), carriesContent: false)
        }
        return VerificationResult(kind: .unsigned, reports: [], carriesContent: false)
    }
}
