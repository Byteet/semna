import Foundation
import Security

/// The TLS identity for the browser link: one self-signed certificate valid only for `localhost.cts.md`.
///
/// It is deliberately not a certificate authority. Even if its key were stolen it could not impersonate any other
/// site, and the key itself is created non-extractable in the keychain.
public enum LocalIdentity {
    public static let host = "localhost.cts.md"
    static let label = "Semna browser link"
    /// Apple's limit for TLS certificates that are trusted locally.
    static let validityDays = 825
    static let renewBeforeDays = 30

    public struct Material { public let identity: SecIdentity; public let certificate: SecCertificate; public let der: Data }

    private static func scoped(_ query: [CFString: Any], _ keychain: SecKeychain?) -> CFDictionary {
        var q = query
        if let keychain { q[kSecMatchSearchList] = [keychain] as CFArray }
        return q as CFDictionary
    }

    static func certificate(der: Data, publicKey: Data, sign: (Data) throws -> Data, now: Date = Date()) throws -> Data {
        let name = DER.sequence(
            DER.set([DER.sequence(DER.oid("2.5.4.10"), DER.tlv(0x0C, Data("Semna".utf8)))]),
            DER.set([DER.sequence(DER.oid("2.5.4.3"), DER.tlv(0x0C, Data(host.utf8)))]))
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX"); f.timeZone = TimeZone(identifier: "UTC"); f.dateFormat = "yyMMddHHmmss'Z'"
        func time(_ d: Date) -> Data { DER.tlv(0x17, Data(f.string(from: d).utf8)) }
        let spki = DER.sequence(
            DER.sequence(DER.oid("1.2.840.10045.2.1"), DER.oid("1.2.840.10045.3.1.7")),
            DER.tlv(0x03, Data([0]) + publicKey))
        func ext(_ oid: String, critical: Bool, _ value: Data) -> Data {
            critical ? DER.sequence(DER.oid(oid), DER.bool(true), DER.octet(value)) : DER.sequence(DER.oid(oid), DER.octet(value))
        }
        let extensions = DER.sequence(
            ext("2.5.29.19", critical: true, DER.sequence()),                                   // Not a CA.
            ext("2.5.29.15", critical: true, DER.tlv(0x03, Data([0x07, 0x80]))),                // digitalSignature.
            ext("2.5.29.37", critical: false, DER.sequence(DER.oid("1.3.6.1.5.5.7.3.1"))),      // serverAuth.
            ext("2.5.29.17", critical: true, DER.sequence(DER.tlv(0x82, Data(host.utf8)))))     // This one name.
        var serial = Data(count: 16)
        _ = serial.withUnsafeMutableBytes { SecRandomCopyBytes(kSecRandomDefault, 16, $0.baseAddress!) }
        serial[serial.startIndex] &= 0x7F
        let algorithm = DER.sequence(DER.oid("1.2.840.10045.4.3.2"))
        let tbs = DER.sequence(
            DER.context(0, DER.integer(2)), DER.integer(unsigned: serial), algorithm, name,
            DER.sequence(time(now.addingTimeInterval(-3600)), time(now.addingTimeInterval(TimeInterval(validityDays) * 86400))),
            name, spki, DER.context(3, extensions))
        return DER.sequence(tbs, algorithm, DER.tlv(0x03, Data([0]) + (try sign(tbs))))
    }

    /// macOS labels certificates by subject name and ignores a custom label, so that name is what to search.
    /// The organisation check keeps this from ever matching someone else's certificate for the same host.
    private static func existingCertificate(_ keychain: SecKeychain?) -> SecCertificate? {
        var out: CFTypeRef?
        let q: [CFString: Any] = [kSecClass: kSecClassCertificate, kSecAttrLabel: host, kSecReturnRef: true, kSecMatchLimit: kSecMatchLimitAll]
        guard SecItemCopyMatching(scoped(q, keychain), &out) == errSecSuccess, let all = out as? [SecCertificate] else { return nil }
        return all.first { c in
            (try? Certificate(der: SecCertificateCopyData(c) as Data))?.subject.organization == "Semna"
        }
    }

    private static func identity(for certificate: SecCertificate, _ keychain: SecKeychain?) -> SecIdentity? {
        var id: SecIdentity?
        return SecIdentityCreateWithCertificate(keychain, certificate, &id) == errSecSuccess ? id : nil
    }

    /// Loads the identity, or makes a new one when it is missing or close to expiry.
    public static func loadOrCreate(keychain: SecKeychain? = nil, now: Date = Date()) throws -> Material {
        if let c = existingCertificate(keychain), let id = identity(for: c, keychain) {
            let der = SecCertificateCopyData(c) as Data
            if let parsed = try? Certificate(der: der), parsed.notAfter.timeIntervalSince(now) > TimeInterval(renewBeforeDays) * 86400 {
                return Material(identity: id, certificate: c, der: der)
            }
            remove(keychain: keychain)
        }
        var attributes: [CFString: Any] = [
            kSecAttrKeyType: kSecAttrKeyTypeECSECPrimeRandom,
            kSecAttrKeySizeInBits: 256,
            kSecPrivateKeyAttrs: [kSecAttrIsPermanent: true, kSecAttrLabel: label, kSecAttrIsExtractable: false] as CFDictionary,
        ]
        if let keychain { attributes[kSecUseKeychain] = keychain }
        var error: Unmanaged<CFError>?
        guard let privateKey = SecKeyCreateRandomKey(attributes as CFDictionary, &error), let publicKey = SecKeyCopyPublicKey(privateKey),
              let point = SecKeyCopyExternalRepresentation(publicKey, &error) as Data? else {
            throw SemnaError.io("The browser link certificate could not be created.")
        }
        let der = try certificate(der: Data(), publicKey: point, sign: { message in
            var e: Unmanaged<CFError>?
            guard let s = SecKeyCreateSignature(privateKey, .ecdsaSignatureMessageX962SHA256, message as CFData, &e) as Data? else {
                throw SemnaError.io("The browser link certificate could not be created.")
            }
            return s
        }, now: now)
        guard let c = SecCertificateCreateWithData(nil, der as CFData) else { throw SemnaError.io("The browser link certificate could not be created.") }
        var add: [CFString: Any] = [kSecClass: kSecClassCertificate, kSecValueRef: c]
        if let keychain { add[kSecUseKeychain] = keychain }
        let added = SecItemAdd(add as CFDictionary, nil)
        guard added == errSecSuccess || added == errSecDuplicateItem, let id = identity(for: c, keychain) else {
            throw SemnaError.io("The browser link certificate could not be created.")
        }
        return Material(identity: id, certificate: c, der: der)
    }

    /// True when this Mac already trusts the certificate for TLS to the local host name.
    public static func isTrusted(_ certificate: SecCertificate) -> Bool {
        var trust: SecTrust?
        let policy = SecPolicyCreateSSL(true, host as CFString)
        guard SecTrustCreateWithCertificates(certificate, policy, &trust) == errSecSuccess, let trust else { return false }
        return SecTrustEvaluateWithError(trust, nil)
    }

    /// Asks macOS to trust the certificate for TLS only. macOS shows its own password prompt.
    public static func requestTrust(_ certificate: SecCertificate) throws {
        let settings: [String: Any] = [
            kSecTrustSettingsPolicy: SecPolicyCreateSSL(true, nil),
            kSecTrustSettingsResult: SecTrustSettingsResult.trustRoot.rawValue,
        ]
        let status = SecTrustSettingsSetTrustSettings(certificate, .user, [settings] as CFArray)
        guard status == errSecSuccess else { throw SemnaError.refused("The browser link certificate was not trusted.") }
    }

    /// Removes the certificate, its trust and its key.
    public static func remove(keychain: SecKeychain? = nil) {
        if let c = existingCertificate(keychain) {
            _ = SecTrustSettingsRemoveTrustSettings(c, .user)
            SecItemDelete(scoped([kSecClass: kSecClassCertificate, kSecValueRef: c], keychain))
        }
        SecItemDelete(scoped([kSecClass: kSecClassKey, kSecAttrLabel: label], keychain))
    }
}
