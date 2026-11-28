import Foundation
import Security

/// The Moldovan PKI anchors shipped in MoldSign's public trust list.
public struct TrustStore: Sendable {
    public let certificates: [Certificate]
    public static let moldova: TrustStore = {
        TrustStore(certificates: TrustAnchors.base64DER.compactMap { Data(base64Encoded: $0) }.compactMap { try? Certificate(der: $0) })
    }()
    public init(certificates: [Certificate]) { self.certificates = certificates }

    /// Issuer chain for a leaf, excluding the leaf and the self-signed root.
    public func chain(for leaf: Certificate, extra: [Certificate] = []) -> [Certificate] {
        let pool = certificates + extra
        var chain: [Certificate] = []
        var current = leaf
        while chain.count < 8 {
            guard current.issuerDER != current.subjectDER,
                  let next = pool.first(where: { $0.subjectDER == current.issuerDER && $0.der != current.der }) else { break }
            if next.issuerDER == next.subjectDER { break }
            chain.append(next)
            current = next
        }
        return chain
    }

    /// The certification path from the certificate up to its root, as far as it can be followed.
    public func path(for leaf: Certificate, extra: [Certificate] = []) -> [Certificate] {
        let pool = certificates + extra
        var out = [leaf]
        var current = leaf
        while out.count < 9, current.issuerDER != current.subjectDER,
              let next = pool.first(where: { $0.subjectDER == current.issuerDER && $0.der != current.der }), !out.contains(next) {
            out.append(next)
            current = next
        }
        return out
    }

    public enum Outcome: Hashable, Sendable {
        case trusted
        case untrusted(String)
    }

    /// Evaluates a certificate at a point in time against these anchors.
    public func evaluate(_ leaf: Certificate, at date: Date, intermediates: [Certificate] = [], checkRevocation: Bool = false) -> Outcome {
        guard let leafRef = leaf.secCertificate() else { return .untrusted("Unreadable certificate") }
        let extra = (intermediates + certificates).filter { $0.der != leaf.der }.compactMap { $0.secCertificate() }
        var policies: [SecPolicy] = [SecPolicyCreateBasicX509()]
        if checkRevocation, let revocation = SecPolicyCreateRevocation(CFOptionFlags(kSecRevocationUseAnyAvailableMethod)) {
            policies.append(revocation)
        }
        var trust: SecTrust?
        let status = SecTrustCreateWithCertificates(([leafRef] + extra) as CFArray, policies as CFArray, &trust)
        guard status == errSecSuccess, let trust else { return .untrusted("Trust evaluation could not start") }
        let anchors = certificates.filter { $0.issuerDER == $0.subjectDER }.compactMap { $0.secCertificate() }
        SecTrustSetAnchorCertificates(trust, anchors as CFArray)
        SecTrustSetAnchorCertificatesOnly(trust, true)
        SecTrustSetVerifyDate(trust, date as CFDate)
        SecTrustSetNetworkFetchAllowed(trust, checkRevocation)
        var error: CFError?
        if SecTrustEvaluateWithError(trust, &error) { return .trusted }
        return .untrusted(error.map { CFErrorCopyDescription($0) as String } ?? "Not trusted")
    }
}
