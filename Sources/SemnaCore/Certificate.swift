import Foundation
import Security

/// An X.509 certificate parsed directly from DER, with the fields signing and display need.
public struct Certificate: Identifiable, Hashable, Sendable {
    public let der: Data
    public let subjectDER: Data
    public let issuerDER: Data
    public let serialDER: Data          // INTEGER value bytes
    public let subject: DistinguishedName
    public let issuer: DistinguishedName
    public let notBefore: Date
    public let notAfter: Date
    public let keyUsage: KeyUsage
    public let isRSA: Bool
    public let keyBits: Int
    public let ocspURL: String?
    public let policyOID: String?
    public let crlURLs: [String]
    public let extendedKeyUsage: [String]
    /// The contents of the subjectPublicKey BIT STRING, which OCSP hashes.
    public let publicKeyBits: Data

    public var id: Data { der }
    public static func == (a: Certificate, b: Certificate) -> Bool { a.der == b.der }
    public func hash(into h: inout Hasher) { h.combine(der) }

    public struct KeyUsage: OptionSet, Hashable, Sendable {
        public let rawValue: UInt16
        public init(rawValue: UInt16) { self.rawValue = rawValue }
        public static let digitalSignature = KeyUsage(rawValue: 1 << 0)
        public static let nonRepudiation = KeyUsage(rawValue: 1 << 1)
        public static let keyEncipherment = KeyUsage(rawValue: 1 << 2)
        public static let dataEncipherment = KeyUsage(rawValue: 1 << 3)
        public static let keyCertSign = KeyUsage(rawValue: 1 << 5)
    }

    public var canSign: Bool {
        keyUsage.isEmpty || keyUsage.contains(.digitalSignature) || keyUsage.contains(.nonRepudiation)
    }
    public var canDecrypt: Bool {
        keyUsage.isEmpty || keyUsage.contains(.keyEncipherment) || keyUsage.contains(.dataEncipherment)
    }
    public var allowsTimestamping: Bool { extendedKeyUsage.contains("1.3.6.1.5.5.7.3.8") }
    public var allowsOCSPSigning: Bool { extendedKeyUsage.contains("1.3.6.1.5.5.7.3.9") }
    public var displayName: String { subject.commonName ?? subject.rfc2253 }
    public var isExpired: Bool { notAfter < Date() }
    public func daysUntilExpiry(from now: Date = Date()) -> Int {
        Int((notAfter.timeIntervalSince(now) / 86400).rounded(.down))
    }
    /// Serial as a decimal string, as XAdES requires.
    public var serialDecimal: String { Self.decimal(serialDER) }
    public var serialHex: String { serialDER.hex.uppercased() }
    public var sha256: Data { HashAlgorithm.sha256.hash(der) }

    public init(der: Data) throws {
        self.der = der
        let root = try ASN1.parse(der)
        let tbs = try root.child(0)
        var i = 0
        if try tbs.child(0).tag == 0xA0 { i = 1 }
        serialDER = try tbs.child(i).content
        let issuerNode = try tbs.child(i + 2)
        issuerDER = issuerNode.raw
        issuer = DistinguishedName(node: issuerNode)
        let validity = try tbs.child(i + 3)
        guard let nb = try validity.child(0).date, let na = try validity.child(1).date else {
            throw SemnaError.malformedFile("certificate dates")
        }
        notBefore = nb; notAfter = na
        let subjectNode = try tbs.child(i + 4)
        subjectDER = subjectNode.raw
        subject = DistinguishedName(node: subjectNode)
        let spki = try tbs.child(i + 5)
        let keyOID = try spki.child(0).child(0).oid
        isRSA = keyOID == OID.rsaEncryption
        var bits = 0
        if isRSA {
            let bitString = try spki.child(1).content.dropFirst()
            if let rsa = try? ASN1.parse(Data(bitString)), let mod = try? rsa.child(0).content {
                bits = (mod.first == 0 ? mod.count - 1 : mod.count) * 8
            }
        }
        keyBits = bits
        var usage: KeyUsage = []
        var ocsp: String?
        var policy: String?
        var crl: [String] = []
        var eku: [String] = []
        if let ext = tbs.children.first(where: { $0.tag == 0xA3 }), let list = ext.children.first {
            for e in list.children {
                guard let id = e.children.first?.oid, let value = e.children.last else { continue }
                if id == OID.keyUsage, let inner = try? ASN1.parse(value.content), inner.content.count >= 2 {
                    let bytes = [UInt8](inner.content)
                    var v: UInt16 = 0
                    for bit in 0..<9 {
                        let index = 1 + bit / 8
                        guard index < bytes.count else { break }
                        if bytes[index] & (0x80 >> UInt8(bit % 8)) != 0 { v |= 1 << UInt16(bit) }
                    }
                    usage = KeyUsage(rawValue: v)
                } else if id == "2.5.29.31", let inner = try? ASN1.parse(value.content) {
                    for point in inner.children {
                        // DistributionPoint: [0] name, [0] fullName, [6] URI.
                        for name in point.children.first?.children.first?.children ?? [] where name.tag == 0x86 {
                            if let s = String(data: name.content, encoding: .ascii) { crl.append(s) }
                        }
                    }
                } else if id == "2.5.29.37", let inner = try? ASN1.parse(value.content) {
                    eku = inner.children.compactMap(\.oid)
                } else if id == "2.5.29.32", let inner = try? ASN1.parse(value.content) {
                    policy = inner.children.first?.children.first?.oid
                } else if id == OID.authorityInfoAccess, let inner = try? ASN1.parse(value.content) {
                    for desc in inner.children where desc.children.first?.oid == OID.ocsp {
                        if let loc = desc.children.last, let s = String(data: loc.content, encoding: .ascii) { ocsp = s }
                    }
                }
            }
        }
        keyUsage = usage
        ocspURL = ocsp
        policyOID = policy
        crlURLs = crl
        extendedKeyUsage = eku
        publicKeyBits = Data((try? spki.child(1).content.dropFirst()) ?? Data())
    }

    public func secCertificate() -> SecCertificate? { SecCertificateCreateWithData(nil, der as CFData) }

    public func publicKey() -> SecKey? { secCertificate().flatMap(SecCertificateCopyKey) }

    public func verify(signature: Data, over message: Data, hash: HashAlgorithm) -> Bool {
        guard let key = publicKey() else { return false }
        return SecKeyVerifySignature(key, hash.verifyAlgorithm, message as CFData, signature as CFData, nil)
    }

    public func verify(signature: Data, over message: Data, algorithm: SignatureAlgorithm) -> Bool {
        guard let key = publicKey() else { return false }
        let alg = algorithm.padding == .pss ? algorithm.hash.pssVerifyAlgorithm : algorithm.hash.verifyAlgorithm
        return SecKeyVerifySignature(key, alg, message as CFData, signature as CFData, nil)
    }

    static func decimal(_ bytes: Data) -> String {
        var digits: [UInt8] = [0]
        for byte in bytes {
            var carry = Int(byte)
            for i in digits.indices {
                let v = Int(digits[i]) * 256 + carry
                digits[i] = UInt8(v % 10)
                carry = v / 10
            }
            while carry > 0 { digits.append(UInt8(carry % 10)); carry /= 10 }
        }
        return String(digits.reversed().map { Character(UnicodeScalar($0 + 48)) })
    }
}

public struct DistinguishedName: Hashable, Sendable {
    public struct Item: Hashable, Sendable { public let oid: String; public let value: String }
    public let items: [Item]

    init(node: ASN1) {
        var found: [Item] = []
        for rdn in node.children {
            for atv in rdn.children {
                if let o = atv.children.first?.oid, let s = atv.children.last?.string {
                    found.append(Item(oid: o, value: s))
                }
            }
        }
        items = found
    }

    public func value(_ oid: String) -> String? { items.first { $0.oid == oid }?.value }
    public var commonName: String? { value("2.5.4.3") }
    public var organization: String? { value("2.5.4.10") }
    public var country: String? { value("2.5.4.6") }
    public var serialNumber: String? { value("2.5.4.5") }
    public var email: String? { value("1.2.840.113549.1.9.1") }

    private static let short: [String: String] = [
        "2.5.4.3": "CN", "2.5.4.6": "C", "2.5.4.7": "L", "2.5.4.8": "ST", "2.5.4.10": "O", "2.5.4.11": "OU",
    ]

    /// RFC 2253 form: reversed order, known short names, other attributes as dotted OID.
    public var rfc2253: String {
        items.reversed().map { item in
            let key = Self.short[item.oid] ?? item.oid
            return "\(key)=\(Self.escape(item.value))"
        }.joined(separator: ",")
    }

    /// The name as MoldSign's library writes it into XML signatures, with anything beyond ASCII as escaped UTF-8 bytes,
    /// such as `Chi\\C8\\99in\\C4\\83u`. Services comparing this text may expect exactly that form.
    public var signatureText: String {
        items.reversed().map { item in
            let key = Self.short[item.oid] ?? item.oid
            var value = ""
            for byte in Array(Self.escape(item.value).utf8) {
                if byte < 0x80 { value.unicodeScalars.append(Unicode.Scalar(byte)) } else { value += String(format: "\\%02X", byte) }
            }
            return "\(key)=\(value)"
        }.joined(separator: ",")
    }

    private static func escape(_ s: String) -> String {
        var out = ""
        for (i, c) in s.enumerated() {
            if ",+\"\\<>;".contains(c) || (i == 0 && (c == "#" || c == " ")) || (i == s.count - 1 && c == " ") { out.append("\\") }
            out.append(c)
        }
        return out
    }
}
