import Foundation

extension Certificate {
    /// True when the certificate declares itself qualified: an ETSI QcCompliance statement (0.4.0.1862.1.1) in its
    /// qcStatements, or an ETSI EN 319 411-2 qualified policy (0.4.0.194112.1.x). Read from the certificate only.
    public var isQualified: Bool {
        if let p = policyOID, p.hasPrefix("0.4.0.194112.1.") { return true }
        // The DER of OID 0.4.0.1862.1.1. It only ever appears inside a qcStatements extension.
        return der.range(of: Data([0x06, 0x06, 0x04, 0x00, 0x8E, 0x46, 0x01, 0x01])) != nil
    }

    /// A short name for who issued it: "STISC" for STISC's authorities, otherwise the issuer's common name.
    public var issuerShortName: String {
        if let o = issuer.organization, o.uppercased().contains("STISC") { return "STISC" }
        return issuer.commonName ?? issuer.organization ?? issuer.rfc2253
    }

    /// The share of the validity period still ahead, from 1 (just issued) to 0 (expired).
    public func remainingFraction(at now: Date = Date()) -> Double {
        let total = notAfter.timeIntervalSince(notBefore)
        guard total > 0 else { return 0 }
        return min(max(notAfter.timeIntervalSince(now) / total, 0), 1)
    }
}
