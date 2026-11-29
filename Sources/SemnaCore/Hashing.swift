import CommonCrypto
import CryptoKit
import Foundation

public enum HashAlgorithm: String, Sendable, Codable, CaseIterable {
    case sha1, sha256, sha384, sha512

    public init?(oid: String) {
        switch oid {
        case OID.sha1, OID.sha1WithRSA: self = .sha1
        case OID.sha256, OID.sha256WithRSA: self = .sha256
        case OID.sha384, OID.sha384WithRSA: self = .sha384
        case OID.sha512, OID.sha512WithRSA: self = .sha512
        default: return nil
        }
    }

    public var oid: String {
        switch self {
        case .sha1: OID.sha1
        case .sha256: OID.sha256
        case .sha384: OID.sha384
        case .sha512: OID.sha512
        }
    }

    public func hash(_ d: Data) -> Data {
        switch self {
        case .sha1: Data(Insecure.SHA1.hash(data: d))
        case .sha256: Data(SHA256.hash(data: d))
        case .sha384: Data(SHA384.hash(data: d))
        case .sha512: Data(SHA512.hash(data: d))
        }
    }

    public var displayName: String {
        switch self {
        case .sha1: "SHA-1"
        case .sha256: "SHA-256"
        case .sha384: "SHA-384"
        case .sha512: "SHA-512"
        }
    }

    public var digestURI: String {
        switch self {
        case .sha1: "http://www.w3.org/2000/09/xmldsig#sha1"
        case .sha256: "http://www.w3.org/2001/04/xmlenc#sha256"
        case .sha384: "http://www.w3.org/2001/04/xmldsig-more#sha384"
        case .sha512: "http://www.w3.org/2001/04/xmlenc#sha512"
        }
    }

    public var pssVerifyAlgorithm: SecKeyAlgorithm {
        switch self {
        case .sha1: .rsaSignatureMessagePSSSHA1
        case .sha256: .rsaSignatureMessagePSSSHA256
        case .sha384: .rsaSignatureMessagePSSSHA384
        case .sha512: .rsaSignatureMessagePSSSHA512
        }
    }

    /// CKM_SHA* and CKG_MGF1_SHA* values for RSA-PSS on a token.
    var pkcs11PSS: (hash: UInt, mgf: UInt) {
        switch self {
        case .sha1: (0x220, 1)
        case .sha256: (0x250, 2)
        case .sha384: (0x260, 3)
        case .sha512: (0x270, 4)
        }
    }

    public var verifyAlgorithm: SecKeyAlgorithm {
        switch self {
        case .sha1: .rsaSignatureMessagePKCS1v15SHA1
        case .sha256: .rsaSignatureMessagePKCS1v15SHA256
        case .sha384: .rsaSignatureMessagePKCS1v15SHA384
        case .sha512: .rsaSignatureMessagePKCS1v15SHA512
        }
    }
}

/// How a document is signed. SHA-1 is deliberately absent: it remains readable when verifying old files, but
/// collisions are practical, so new signatures never use it.
public struct SignatureAlgorithm: Hashable, Codable, Sendable, Identifiable {
    public enum Padding: String, Codable, Sendable { case pkcs1, pss }
    public var hash: HashAlgorithm
    public var padding: Padding
    public init(hash: HashAlgorithm, padding: Padding) { self.hash = hash; self.padding = padding }

    /// What MoldSign produces, and the most widely accepted choice.
    public static let standard = SignatureAlgorithm(hash: .sha256, padding: .pkcs1)

    public static func available(pss: Bool) -> [SignatureAlgorithm] {
        let hashes: [HashAlgorithm] = [.sha256, .sha384, .sha512]
        return hashes.map { SignatureAlgorithm(hash: $0, padding: .pkcs1) }
            + (pss ? hashes.map { SignatureAlgorithm(hash: $0, padding: .pss) } : [])
    }

    public var id: String { name }
    public var name: String { "\(padding == .pss ? "RSA-PSS" : "RSA") \(hash.displayName)" }

    public var xmlURI: String {
        switch (padding, hash) {
        case (.pkcs1, .sha1): "http://www.w3.org/2000/09/xmldsig#rsa-sha1"
        case (.pkcs1, .sha256): "http://www.w3.org/2001/04/xmldsig-more#rsa-sha256"
        case (.pkcs1, .sha384): "http://www.w3.org/2001/04/xmldsig-more#rsa-sha384"
        case (.pkcs1, .sha512): "http://www.w3.org/2001/04/xmldsig-more#rsa-sha512"
        case (.pss, .sha1): "http://www.w3.org/2007/05/xmldsig-more#sha1-rsa-MGF1"
        case (.pss, .sha256): "http://www.w3.org/2007/05/xmldsig-more#sha256-rsa-MGF1"
        case (.pss, .sha384): "http://www.w3.org/2007/05/xmldsig-more#sha384-rsa-MGF1"
        case (.pss, .sha512): "http://www.w3.org/2007/05/xmldsig-more#sha512-rsa-MGF1"
        }
    }

    public init?(xmlURI: String) {
        for padding in [Padding.pkcs1, .pss] {
            for hash in HashAlgorithm.allCases where SignatureAlgorithm(hash: hash, padding: padding).xmlURI == xmlURI {
                self.init(hash: hash, padding: padding)
                return
            }
        }
        return nil
    }

    /// CMS AlgorithmIdentifier for the signature field.
    public var cmsIdentifier: Data {
        guard padding == .pss else { return DER.sequence(DER.oid(OID.rsaEncryption), DER.null()) }
        let hashID = DER.sequence(DER.oid(hash.oid), DER.null())
        let params = DER.sequence(
            DER.context(0, hashID),
            DER.context(1, DER.sequence(DER.oid(OID.mgf1), hashID)),
            DER.context(2, DER.integer(hash.hash(Data()).count)))
        return DER.sequence(DER.oid(OID.rsassaPSS), params)
    }

    /// Reads a CMS signature AlgorithmIdentifier. `digest` is the signer's digest, used by plain rsaEncryption.
    public init?(cms node: ASN1, digest: HashAlgorithm) {
        guard let oid = node.children.first?.oid else { return nil }
        if oid == OID.rsaEncryption {
            self.init(hash: digest, padding: .pkcs1)
        } else if oid == OID.rsassaPSS {
            let hashOID = node.children.last?.children.first { $0.tag == 0xA0 }?.children.first?.children.first?.oid
            // RFC 4055: an absent hash means SHA-1.
            guard let h = hashOID.map({ HashAlgorithm(oid: $0) }) ?? .some(.sha1) else { return nil }
            self.init(hash: h, padding: .pss)
        } else if let h = HashAlgorithm(oid: oid) {
            self.init(hash: h, padding: .pkcs1)
        } else {
            return nil
        }
    }
}

public enum AES {
    public static let blockSize = kCCBlockSizeAES128

    /// AES-CBC with PKCS#7 padding. Returns nil on bad padding or length.
    ///
    /// Decryption runs without CommonCrypto's padding option and checks the padding here, strictly: the last byte
    /// is 1 to 16 and every padding byte equals it. CommonCrypto was seen accepting malformed padding, which made a
    /// wrong password "succeed" with garbage. With no authentication tag in these formats, a wrong key still passes
    /// this check about once in 256 tries (a final byte of 0x01), so callers must not treat success as proof.
    public static func cbc(encrypt: Bool, key: Data, iv: Data, input: Data) -> Data? {
        // CommonCrypto reads a full block of IV from the pointer it is given. The IV of a certificate-encrypted file
        // comes from the file, and a short one made it read past the buffer.
        guard iv.count == blockSize else { return nil }
        if encrypt { return crypt(kCCEncrypt, options: CCOptions(kCCOptionPKCS7Padding), key: key, iv: iv, input: input) }
        guard !input.isEmpty, input.count % blockSize == 0,
              var plain = crypt(kCCDecrypt, options: 0, key: key, iv: iv, input: input) else { return nil }
        guard let unpadded = removePKCS7(plain) else {
            plain.wipe()
            return nil
        }
        return unpadded
    }

    /// The data without its PKCS#7 padding, or nil when the padding is not exactly right.
    public static func removePKCS7(_ data: Data) -> Data? {
        guard !data.isEmpty, data.count % blockSize == 0, let last = data.last else { return nil }
        let n = Int(last)
        guard (1...blockSize).contains(n), data.suffix(n).allSatisfy({ $0 == last }) else { return nil }
        return Data(data.dropLast(n))
    }

    private static func crypt(_ op: Int, options: CCOptions, key: Data, iv: Data, input: Data) -> Data? {
        var output = Data(count: input.count + blockSize)
        let capacity = output.count
        var moved = 0
        let status = output.withUnsafeMutableBytes { o in
            input.withUnsafeBytes { i in
                key.withUnsafeBytes { k in
                    iv.withUnsafeBytes { v in
                        CCCrypt(CCOperation(op), CCAlgorithm(kCCAlgorithmAES), options, k.baseAddress, key.count, v.baseAddress,
                                i.baseAddress, input.count, o.baseAddress, capacity, &moved)
                    }
                }
            }
        }
        guard status == kCCSuccess else { return nil }
        return output.prefix(moved)
    }
}

extension Data {
    public var hex: String { map { String(format: "%02x", $0) }.joined() }
    /// Best effort removal of a secret from memory.
    public mutating func wipe() { withUnsafeMutableBytes { memset_s($0.baseAddress, $0.count, 0, $0.count) } }
}
