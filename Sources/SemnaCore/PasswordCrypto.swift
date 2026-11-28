import Foundation
import Security

/// MoldSign's password file format:
/// 16 byte salt, 16 byte IV, SHA-512 of the key size as text ("128"/"192"/"256"), then AES-CBC with PKCS#7.
/// The key comes from BouncyCastle's PBEWithSHA256And...BitAES-CBC-BC: PKCS#12 KDF, SHA-256, 65537 rounds.
public enum PasswordCrypto {
    public static let iterations = 65537
    public static let keySizes = [128, 192, 256]

    /// PKCS#12 v1.0 appendix B key derivation. ID 1 is key material, ID 2 an IV.
    public static func pkcs12Key(password: String, salt: Data, iterations: Int, bytes: Int, hash: HashAlgorithm = .sha256, id: UInt8 = 1) -> Data {
        let u = hash.hash(Data()).count, v = 64
        // BMPString with a two byte terminator.
        var pw = Data()
        for unit in password.utf16 { pw.append(UInt8(unit >> 8)); pw.append(UInt8(unit & 0xFF)) }
        pw.append(contentsOf: [0, 0])
        defer { pw.wipe() }
        func fill(_ d: Data) -> [UInt8] {
            guard !d.isEmpty else { return [] }
            let length = v * ((d.count + v - 1) / v)
            let src = [UInt8](d)
            return (0..<length).map { src[$0 % src.count] }
        }
        var I = fill(salt) + fill(pw)
        let D = [UInt8](repeating: id, count: v)
        var out = Data()
        while out.count < bytes {
            var A = hash.hash(Data(D + I))
            for _ in 1..<iterations { A = hash.hash(A) }
            out.append(A)
            if out.count >= bytes { break }
            let aBytes = [UInt8](A)
            let B = (0..<v).map { aBytes[$0 % u] }
            for block in stride(from: 0, to: I.count, by: v) {
                var carry = 1
                for k in stride(from: v - 1, through: 0, by: -1) {
                    let sum = Int(I[block + k]) + Int(B[k]) + carry
                    I[block + k] = UInt8(sum & 0xFF)
                    carry = sum >> 8
                }
            }
        }
        return out.prefix(bytes)
    }

    private static func tag(_ bits: Int) -> Data { HashAlgorithm.sha512.hash(Data(String(bits).utf8)) }

    public static func encrypt(_ plain: Data, password: String, keyBits: Int = 256) throws -> Data {
        guard keySizes.contains(keyBits) else { throw SemnaError.refused("Unsupported key size.") }
        var salt = Data(count: 16), iv = Data(count: 16)
        guard salt.withUnsafeMutableBytes({ SecRandomCopyBytes(kSecRandomDefault, 16, $0.baseAddress!) }) == errSecSuccess,
              iv.withUnsafeMutableBytes({ SecRandomCopyBytes(kSecRandomDefault, 16, $0.baseAddress!) }) == errSecSuccess else {
            throw SemnaError.io("The system random generator failed.")
        }
        var key = pkcs12Key(password: password, salt: salt, iterations: iterations, bytes: keyBits / 8)
        defer { key.wipe() }
        guard let cipher = AES.cbc(encrypt: true, key: key, iv: iv, input: plain) else { throw SemnaError.io("Encryption failed.") }
        return salt + iv + tag(keyBits) + cipher
    }

    public static func decrypt(_ file: Data, password: String) throws -> Data {
        if file.first == 0x30, file.count < 16 + 16 + 64 + 16 { return try LegacyPasswordFile.decrypt(file, password: password) }
        guard file.count >= 16 + 16 + 64 + 16 else { throw SemnaError.malformedFile("too short") }
        let start = file.startIndex
        let salt = file[start..<(start + 16)]
        let iv = file[(start + 16)..<(start + 32)]
        let fileTag = file[(start + 32)..<(start + 96)]
        guard let bits = keySizes.first(where: { tag($0) == Data(fileTag) }) else {
            // No size tag: older MoldSign CMS password files (3DES, DES, RC2).
            if file.first == 0x30 { return try LegacyPasswordFile.decrypt(file, password: password) }
            throw SemnaError.malformedFile("unknown encrypted format")
        }
        var key = pkcs12Key(password: password, salt: Data(salt), iterations: iterations, bytes: bits / 8)
        defer { key.wipe() }
        guard let plain = AES.cbc(encrypt: false, key: key, iv: Data(iv), input: Data(file[(start + 96)...])) else {
            throw SemnaError.wrongPassword
        }
        return plain
    }
}
