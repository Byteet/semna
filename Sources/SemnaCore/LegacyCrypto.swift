import CommonCrypto
import CryptoKit
import Foundation

/// Reads files made by older MoldSign versions. Semna only ever decrypts these ciphers and never creates them,
/// because 3DES, DES and RC2 are no longer safe for new files.
enum LegacyCipher {
    static let tripleDES = "1.2.840.113549.3.7"
    static let des = "1.3.14.3.2.7"
    static let rc2 = "1.2.840.113549.3.2"

    static func decrypt(algorithm: CCAlgorithm, key: Data, iv: Data, input: Data) -> Data? {
        // DES, 3DES and RC2 all use 8 byte blocks, and CommonCrypto reads a whole block of IV. The IV comes from the
        // file, so a shorter one made it read past the buffer.
        guard iv.count == 8 else { return nil }
        var out = Data(count: input.count + 16)
        var moved = 0
        let capacity = out.count
        let rv = out.withUnsafeMutableBytes { o in
            input.withUnsafeBytes { i in
                key.withUnsafeBytes { k in
                    iv.withUnsafeBytes { v in
                        CCCrypt(CCOperation(kCCDecrypt), algorithm, CCOptions(0), k.baseAddress, key.count, v.baseAddress,
                                i.baseAddress, input.count, o.baseAddress, capacity, &moved)
                    }
                }
            }
        }
        guard rv == kCCSuccess, moved >= 8, moved % 8 == 0 else { return nil }
        // Checked here, because the system call does not reject bad padding for these ciphers. A wrong password shows
        // up as bad padding, and these formats have no stronger check, so about 1 wrong password in 256 slips through.
        let bytes = [UInt8](out.prefix(moved))
        guard let pad = bytes.last, (1...8).contains(pad), bytes.suffix(Int(pad)).allSatisfy({ $0 == pad }) else { return nil }
        return Data(bytes.dropLast(Int(pad)))
    }

    /// The content encryption of a certificate-encrypted file.
    static func decryptContent(oid: String, parameters: ASN1, key: Data, input: Data) throws -> Data? {
        switch oid {
        case tripleDES: return decrypt(algorithm: CCAlgorithm(kCCAlgorithm3DES), key: key, iv: parameters.content, input: input)
        case des: return decrypt(algorithm: CCAlgorithm(kCCAlgorithmDES), key: key, iv: parameters.content, input: input)
        case rc2:
            // Either a bare IV, or a SEQUENCE of the version and IV.
            let iv = parameters.tag == 0x30 ? (parameters.children.last?.content ?? Data()) : parameters.content
            return decrypt(algorithm: CCAlgorithm(kCCAlgorithmRC2), key: key, iv: iv, input: input)
        default: throw SemnaError.legacyEncryption
        }
    }
}

/// CMS EncryptedData protected by a password, MoldSign's older `.symmetric.p7m` files.
enum LegacyPasswordFile {
    static let encryptedData = "1.2.840.113549.1.7.6"
    static let sha3DES = "1.2.840.113549.1.12.1.3"
    static let sha2DES = "1.2.840.113549.1.12.1.4"
    static let sha40RC2 = "1.2.840.113549.1.12.1.6"
    static let sha128RC2 = "1.2.840.113549.1.12.1.5"
    static let md5DES = "1.2.840.113549.1.5.3"
    static let sha1DES = "1.2.840.113549.1.5.10"

    /// PBKDF1, for the PKCS#5 v1.5 schemes.
    private static func pbkdf1(password: String, salt: Data, iterations: Int, md5: Bool) -> Data {
        var d = Data(password.utf8) + salt
        defer { d.wipe() }
        for _ in 0..<max(iterations, 1) {
            d = md5 ? Data(Insecure.MD5.hash(data: d)) : Data(Insecure.SHA1.hash(data: d))
        }
        return d
    }

    static func decrypt(_ file: Data, password: String) throws -> Data {
        let root = try ASN1.parse(file)
        // MoldSign writes the EncryptedData on its own. The standard wraps it in a ContentInfo, and both are accepted.
        let body: ASN1
        if try root.child(0).tag == 0x06 {
            guard try root.child(0).oid == encryptedData else { throw SemnaError.legacyEncryption }
            body = try root.child(1).child(0)
        } else {
            body = root
        }
        guard try body.child(0).tag == 0x02, body.children.count >= 2 else { throw SemnaError.legacyEncryption }
        let info = try body.child(1)
        let algorithm = try info.child(1)
        guard let oid = try algorithm.child(0).oid else { throw SemnaError.legacyEncryption }
        let parameters = try algorithm.child(1)
        let salt = try parameters.child(0).content
        var iterations = 0
        for b in try parameters.child(1).content.prefix(4) { iterations = iterations << 8 | Int(b) }
        guard iterations > 0, iterations < 20_000_000 else { throw SemnaError.malformedFile("iterations") }
        // A constructed value holds its data in pieces, as BER allows.
        let holder = try info.child(2)
        let cipher = holder.children.isEmpty ? holder.content : holder.children.reduce(into: Data()) { $0.append($1.content) }

        var key: Data, iv: Data, kind: CCAlgorithm
        func pkcs12(_ bytes: Int) -> (Data, Data) {
            (PasswordCrypto.pkcs12Key(password: password, salt: salt, iterations: iterations, bytes: bytes, hash: .sha1, id: 1),
             PasswordCrypto.pkcs12Key(password: password, salt: salt, iterations: iterations, bytes: 8, hash: .sha1, id: 2))
        }
        switch oid {
        case sha3DES: (key, iv) = pkcs12(24); kind = CCAlgorithm(kCCAlgorithm3DES)
        case sha2DES:
            (key, iv) = pkcs12(16); kind = CCAlgorithm(kCCAlgorithm3DES)
            key += key.prefix(8)
        case sha40RC2: (key, iv) = pkcs12(5); kind = CCAlgorithm(kCCAlgorithmRC2)
        case sha128RC2: (key, iv) = pkcs12(16); kind = CCAlgorithm(kCCAlgorithmRC2)
        case md5DES, sha1DES:
            let material = pbkdf1(password: password, salt: salt, iterations: iterations, md5: oid == md5DES)
            key = material.prefix(8); iv = material.dropFirst(8).prefix(8); kind = CCAlgorithm(kCCAlgorithmDES)
        default: throw SemnaError.legacyEncryption
        }
        defer { key.wipe() }
        guard let plain = LegacyCipher.decrypt(algorithm: kind, key: Data(key), iv: Data(iv), input: cipher) else { throw SemnaError.wrongPassword }
        return plain
    }
}
