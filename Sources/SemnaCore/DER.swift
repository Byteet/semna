import Foundation

/// A parsed BER/DER node. Tolerates indefinite lengths, because MoldSign's CMS files use them.
public struct ASN1 {
    public let tag: UInt8
    public let raw: Data         // Whole element, header included.
    public let content: Data     // Value bytes. Empty for constructed indefinite.
    public let children: [ASN1]

    public var isConstructed: Bool { tag & 0x20 != 0 }
    public var tagNumber: UInt8 { tag & 0x1F }
    public var isContextSpecific: Bool { tag & 0xC0 == 0x80 }

    public static func parse(_ data: Data) throws -> ASN1 {
        var bytes = [UInt8](data)
        var pos = 0
        let node = try bytes.withUnsafeMutableBufferPointer { buf -> ASN1 in
            try parseNode(UnsafeBufferPointer(buf), &pos, depth: 0)
        }
        return node
    }

    private static func parseNode(_ b: UnsafeBufferPointer<UInt8>, _ pos: inout Int, depth: Int) throws -> ASN1 {
        guard depth < 64 else { throw SemnaError.malformedFile("ASN.1 nesting too deep") }
        let start = pos
        guard pos < b.count else { throw SemnaError.malformedFile("truncated ASN.1") }
        let tag = b[pos]; pos += 1
        guard tag & 0x1F != 0x1F else { throw SemnaError.malformedFile("unsupported ASN.1 tag") }
        guard pos < b.count else { throw SemnaError.malformedFile("truncated ASN.1 length") }
        let first = b[pos]; pos += 1
        var length = -1
        if first < 0x80 {
            length = Int(first)
        } else if first != 0x80 {
            let n = Int(first & 0x7F)
            guard n <= 8, pos + n <= b.count else { throw SemnaError.malformedFile("bad ASN.1 length") }
            var v = 0
            for _ in 0..<n {
                guard v < (Int.max >> 8) else { throw SemnaError.malformedFile("bad ASN.1 length") }
                v = v << 8 | Int(b[pos]); pos += 1
            }
            length = v
        }
        let constructed = tag & 0x20 != 0
        func slice(_ a: Int, _ z: Int) -> Data { Data(b[a..<z]) }
        if length < 0 {
            guard constructed else { throw SemnaError.malformedFile("indefinite primitive") }
            var kids: [ASN1] = []
            while true {
                guard pos + 2 <= b.count else { throw SemnaError.malformedFile("unterminated ASN.1") }
                if b[pos] == 0, b[pos + 1] == 0 { pos += 2; break }
                kids.append(try parseNode(b, &pos, depth: depth + 1))
            }
            return ASN1(tag: tag, raw: slice(start, pos), content: Data(), children: kids)
        }
        guard length <= b.count - pos else { throw SemnaError.malformedFile("ASN.1 length past end") }
        let contentStart = pos
        let end = pos + length
        var kids: [ASN1] = []
        if constructed {
            while pos < end { kids.append(try parseNode(b, &pos, depth: depth + 1)) }
            guard pos == end else { throw SemnaError.malformedFile("ASN.1 overrun") }
        }
        pos = end
        return ASN1(tag: tag, raw: slice(start, end), content: slice(contentStart, end), children: kids)
    }

    /// Value of an OCTET STRING, joining segments when constructed.
    public var octets: Data {
        if !isConstructed { return content }
        return children.reduce(into: Data()) { $0.append($1.octets) }
    }

    public var oid: String? {
        guard tag == 0x06, !content.isEmpty else { return nil }
        var parts: [UInt64] = []
        var v: UInt64 = 0
        for (i, byte) in content.enumerated() {
            v = v << 7 | UInt64(byte & 0x7F)
            if byte & 0x80 == 0 {
                if i < content.count && parts.isEmpty {
                    let a = min(v / 40, 2)
                    parts.append(a); parts.append(v - a * 40)
                } else { parts.append(v) }
                v = 0
            }
        }
        return parts.map(String.init).joined(separator: ".")
    }

    public var string: String? {
        switch tag {
        case 0x0C, 0x13, 0x16, 0x14, 0x12: return String(data: content, encoding: .utf8) ?? String(data: content, encoding: .isoLatin1)
        case 0x1E: return String(data: content, encoding: .utf16BigEndian)
        default: return nil
        }
    }

    public var date: Date? {
        guard let s = String(data: content, encoding: .ascii) else { return nil }
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone(identifier: "UTC")
        if tag == 0x17 { f.dateFormat = "yyMMddHHmmss'Z'"; return f.date(from: s) }
        if tag == 0x18 {
            let trimmed = s.replacingOccurrences(of: #"\.\d+"#, with: "", options: .regularExpression)
            f.dateFormat = "yyyyMMddHHmmss'Z'"
            return f.date(from: trimmed)
        }
        return nil
    }

    /// Element at index, used while walking fixed structures, with a readable failure.
    public func child(_ i: Int) throws -> ASN1 {
        guard children.indices.contains(i) else { throw SemnaError.malformedFile("missing ASN.1 field") }
        return children[i]
    }
}

/// DER writer. Every helper returns complete encoded bytes.
public enum DER {
    public static func tlv(_ tag: UInt8, _ value: Data) -> Data {
        var out = Data([tag])
        let n = value.count
        if n < 0x80 {
            out.append(UInt8(n))
        } else {
            var bytes: [UInt8] = []
            var v = n
            while v > 0 { bytes.insert(UInt8(v & 0xFF), at: 0); v >>= 8 }
            out.append(0x80 | UInt8(bytes.count))
            out.append(contentsOf: bytes)
        }
        out.append(value)
        return out
    }
    public static func sequence(_ parts: Data...) -> Data { tlv(0x30, parts.reduce(Data(), +)) }
    public static func sequence(_ parts: [Data]) -> Data { tlv(0x30, parts.reduce(Data(), +)) }
    /// DER SET OF, sorted as X.690 requires.
    public static func set(_ parts: [Data]) -> Data {
        let sorted = parts.sorted { $0.lexicographicallyPrecedes($1) }
        return tlv(0x31, sorted.reduce(Data(), +))
    }
    public static func context(_ n: UInt8, constructed: Bool = true, _ value: Data) -> Data {
        tlv(0x80 | n | (constructed ? 0x20 : 0), value)
    }
    public static func octet(_ v: Data) -> Data { tlv(0x04, v) }
    public static func null() -> Data { Data([0x05, 0x00]) }
    public static func bool(_ v: Bool) -> Data { Data([0x01, 0x01, v ? 0xFF : 0x00]) }
    public static func integer(_ v: Int) -> Data {
        var bytes: [UInt8] = []
        var x = v
        repeat { bytes.insert(UInt8(x & 0xFF), at: 0); x >>= 8 } while x > 0
        if bytes[0] & 0x80 != 0 { bytes.insert(0, at: 0) }
        return tlv(0x02, Data(bytes))
    }
    public static func integer(unsigned raw: Data) -> Data {
        var b = [UInt8](raw)
        while b.count > 1 && b[0] == 0 { b.removeFirst() }
        if b.isEmpty { b = [0] }
        if b[0] & 0x80 != 0 { b.insert(0, at: 0) }
        return tlv(0x02, Data(b))
    }
    public static func oid(_ dotted: String) -> Data {
        let parts = dotted.split(separator: ".").compactMap { UInt64($0) }
        precondition(parts.count >= 2)
        var body = encodeBase128(parts[0] * 40 + parts[1])
        for p in parts.dropFirst(2) { body.append(encodeBase128(p)) }
        return tlv(0x06, body)
    }
    private static func encodeBase128(_ value: UInt64) -> Data {
        var v = value
        var out = [UInt8(v & 0x7F)]
        v >>= 7
        while v > 0 { out.insert(UInt8(v & 0x7F) | 0x80, at: 0); v >>= 7 }
        return Data(out)
    }
}

public enum OID {
    public static let data = "1.2.840.113549.1.7.1"
    public static let signedData = "1.2.840.113549.1.7.2"
    public static let envelopedData = "1.2.840.113549.1.7.3"
    public static let contentType = "1.2.840.113549.1.9.3"
    public static let messageDigest = "1.2.840.113549.1.9.4"
    public static let signingCertV2 = "1.2.840.113549.1.9.16.2.47"
    public static let signatureTimestamp = "1.2.840.113549.1.9.16.2.14"
    public static let tstInfo = "1.2.840.113549.1.9.16.1.4"
    public static let rsaEncryption = "1.2.840.113549.1.1.1"
    public static let rsassaPSS = "1.2.840.113549.1.1.10"
    public static let mgf1 = "1.2.840.113549.1.1.8"
    public static let signingTime = "1.2.840.113549.1.9.5"
    public static let sha1WithRSA = "1.2.840.113549.1.1.5"
    public static let sha256WithRSA = "1.2.840.113549.1.1.11"
    public static let sha384WithRSA = "1.2.840.113549.1.1.12"
    public static let sha512WithRSA = "1.2.840.113549.1.1.13"
    public static let sha1 = "1.3.14.3.2.26"
    public static let sha256 = "2.16.840.1.101.3.4.2.1"
    public static let sha384 = "2.16.840.1.101.3.4.2.2"
    public static let sha512 = "2.16.840.1.101.3.4.2.3"
    public static let aes128CBC = "2.16.840.1.101.3.4.1.2"
    public static let aes192CBC = "2.16.840.1.101.3.4.1.22"
    public static let aes256CBC = "2.16.840.1.101.3.4.1.42"
    public static let desEDE3CBC = "1.2.840.113549.3.7"
    public static let keyUsage = "2.5.29.15"
    public static let authorityInfoAccess = "1.3.6.1.5.5.7.1.1"
    public static let ocsp = "1.3.6.1.5.5.7.48.1"
}
