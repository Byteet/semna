import Foundation
import Security

/// CMS SignedData as used by PAdES (ETSI.CAdES.detached), matching MoldSign's iText CADES output:
/// SHA-256 with RSA, signingCertificateV2, optional RFC 3161 token as an unsigned attribute.
public enum CMS {
    public static func signingAttributes(digest: Data, certificate: Certificate, signingTime: Date? = nil) -> Data {
        let contentType = DER.sequence(DER.oid(OID.contentType), DER.set([DER.oid(OID.data)]))
        let messageDigest = DER.sequence(DER.oid(OID.messageDigest), DER.set([DER.octet(digest)]))
        let issuerSerial = DER.sequence(
            DER.sequence(DER.context(4, certificate.issuerDER)),
            DER.integer(unsigned: certificate.serialDER))
        // hashAlgorithm is omitted as SHA-256 is the ASN.1 default.
        let certID = DER.sequence(DER.octet(certificate.sha256), issuerSerial)
        let signingCert = DER.sequence(DER.oid(OID.signingCertV2), DER.set([DER.sequence(DER.sequence(certID))]))
        var attrs = [contentType, messageDigest, signingCert]
        if let signingTime {
            let f = DateFormatter()
            f.locale = Locale(identifier: "en_US_POSIX"); f.timeZone = TimeZone(identifier: "UTC"); f.dateFormat = "yyMMddHHmmss'Z'"
            attrs.append(DER.sequence(DER.oid(OID.signingTime), DER.set([DER.tlv(0x17, Data(f.string(from: signingTime).utf8))])))
        }
        return DER.set(attrs)
    }

    /// Builds SignedData over `digest`. `encapsulate` carries the content inside the signature (attached CAdES).
    /// PAdES must leave `signingTime` nil, because the PDF dictionary holds the time.
    public static func signDetached(
        digest: Data, signer: TokenSigner, chain: [Certificate], algorithm: SignatureAlgorithm = .standard,
        signingTime: Date? = nil, encapsulate: Data? = nil, timestamp: ((Data) throws -> Data)? = nil,
        progress: SigningProgress? = nil
    ) throws -> Data {
        let attrs = signingAttributes(digest: digest, certificate: signer.certificate, signingTime: signingTime)
        progress?(.signing)
        let signature = try signer.sign(attrs, algorithm: algorithm)
        var unsigned = Data()
        if let timestamp {
            progress?(.timestamp)
            let token = try timestamp(signature)
            unsigned = DER.context(1, DER.sequence(DER.oid(OID.signatureTimestamp), DER.set([token])))
        }
        let digestAlg = DER.sequence(DER.oid(algorithm.hash.oid), DER.null())
        var signerParts = Data()
        signerParts.append(DER.integer(1))
        signerParts.append(DER.sequence(signer.certificate.issuerDER, DER.integer(unsigned: signer.certificate.serialDER)))
        signerParts.append(digestAlg)
        // [0] IMPLICIT replaces the SET tag of the signed attributes.
        var implicitAttrs = attrs
        implicitAttrs[implicitAttrs.startIndex] = 0xA0
        signerParts.append(implicitAttrs)
        signerParts.append(algorithm.cmsIdentifier)
        signerParts.append(DER.octet(signature))
        signerParts.append(unsigned)
        let signerInfo = DER.tlv(0x30, signerParts)
        let certs = ([signer.certificate] + chain).map(\.der).reduce(Data(), +)
        let encap = encapsulate.map { DER.sequence(DER.oid(OID.data), DER.context(0, DER.octet($0))) } ?? DER.sequence(DER.oid(OID.data))
        let signedData = DER.sequence(
            DER.integer(1),
            DER.set([digestAlg]),
            encap,
            DER.context(0, certs),
            DER.set([signerInfo]))
        return DER.sequence(DER.oid(OID.signedData), DER.context(0, signedData))
    }

    public struct ParsedSignature {
        public let signer: Certificate
        public let certificates: [Certificate]
        public let digestAlgorithm: HashAlgorithm
        public let messageDigest: Data?
        public let signedAttributesDER: Data?
        public let signature: Data
        public let signatureAlgorithm: SignatureAlgorithm?
        public let timestampToken: Data?
        public let content: Data?
        public let signingTime: Date?
    }

    public static func parseSignedData(_ data: Data) throws -> ParsedSignature {
        let root = try ASN1.parse(data)
        guard try root.child(0).oid == OID.signedData else { throw SemnaError.signatureMalformed("not SignedData") }
        let sd = try root.child(1).child(0)
        var encap: Data?
        let encapNode = try sd.child(2)
        if encapNode.children.count > 1 { encap = try encapNode.child(1).child(0).octets }
        var certs: [Certificate] = []
        var signerSet: ASN1?
        for node in sd.children.dropFirst(3) {
            if node.tag == 0xA0 { certs = node.children.compactMap { try? Certificate(der: $0.raw) } }
            if node.tag == 0x31 { signerSet = node }
        }
        guard let si = signerSet?.children.first else { throw SemnaError.signatureMalformed("no signer") }
        let sid = try si.child(1)
        var index = 2
        guard let digestOID = try si.child(index).child(0).oid, let hash = HashAlgorithm(oid: digestOID) else {
            throw SemnaError.signatureMalformed("unknown digest")
        }
        index += 1
        var signedDER: Data?
        var messageDigest: Data?
        var signingTime: Date?
        if try si.child(index).tag == 0xA0 {
            let node = try si.child(index)
            var der = node.raw
            der[der.startIndex] = 0x31
            signedDER = der
            for attr in node.children {
                switch attr.children.first?.oid {
                case OID.messageDigest: messageDigest = try attr.child(1).child(0).octets
                case OID.signingTime: signingTime = try attr.child(1).child(0).date
                default: break
                }
            }
            index += 1
        }
        let algorithm = SignatureAlgorithm(cms: try si.child(index), digest: hash)
        index += 1
        let signature = try si.child(index).octets
        index += 1
        var token: Data?
        if si.children.indices.contains(index), si.children[index].tag == 0xA1 {
            for attr in si.children[index].children where attr.children.first?.oid == OID.signatureTimestamp {
                token = try attr.child(1).child(0).raw
            }
        }
        // sid is IssuerAndSerialNumber for every file this app and MoldSign produce.
        guard sid.tag == 0x30, let serial = try? sid.child(1).content,
              let signer = certs.first(where: { $0.serialDER == serial && $0.issuerDER == (try? sid.child(0).raw) }) else {
            throw SemnaError.signatureMalformed("signer certificate missing")
        }
        return ParsedSignature(signer: signer, certificates: certs, digestAlgorithm: hash, messageDigest: messageDigest,
                               signedAttributesDER: signedDER, signature: signature, signatureAlgorithm: algorithm, timestampToken: token,
                               content: encap, signingTime: signingTime)
    }

    /// Cryptographic check of the signature against the digest of the signed content.
    public static func verify(_ p: ParsedSignature, contentDigest: (HashAlgorithm) -> Data) -> Bool {
        let digest = contentDigest(p.digestAlgorithm)
        if let attrs = p.signedAttributesDER {
            guard p.messageDigest == digest, let algorithm = p.signatureAlgorithm else { return false }
            return p.signer.verify(signature: p.signature, over: attrs, algorithm: algorithm)
        }
        return false
    }

    // MARK: EnvelopedData

    /// Encrypts for a recipient certificate: AES-256-CBC with RSA PKCS#1 key transport.
    public static func envelop(_ plaintext: Data, recipient: Certificate) throws -> Data {
        guard recipient.isRSA, let publicKey = recipient.publicKey() else { throw SemnaError.unsupportedKey }
        var key = Data(count: 32), iv = Data(count: 16)
        guard key.withUnsafeMutableBytes({ SecRandomCopyBytes(kSecRandomDefault, 32, $0.baseAddress!) }) == errSecSuccess,
              iv.withUnsafeMutableBytes({ SecRandomCopyBytes(kSecRandomDefault, 16, $0.baseAddress!) }) == errSecSuccess else {
            throw SemnaError.io("The system random generator failed.")
        }
        defer { key.wipe() }
        guard let ciphertext = AES.cbc(encrypt: true, key: key, iv: iv, input: plaintext) else {
            throw SemnaError.io("Encryption failed.")
        }
        var error: Unmanaged<CFError>?
        guard let wrapped = SecKeyCreateEncryptedData(publicKey, .rsaEncryptionPKCS1, key as CFData, &error) as Data? else {
            throw SemnaError.io("The recipient key could not be used.")
        }
        let recipientInfo = DER.sequence(
            DER.integer(0),
            DER.sequence(recipient.issuerDER, DER.integer(unsigned: recipient.serialDER)),
            DER.sequence(DER.oid(OID.rsaEncryption), DER.null()),
            DER.octet(wrapped))
        let contentInfo = DER.sequence(
            DER.oid(OID.data),
            DER.sequence(DER.oid(OID.aes256CBC), DER.octet(iv)),
            DER.context(0, constructed: false, ciphertext))
        let enveloped = DER.sequence(DER.integer(0), DER.set([recipientInfo]), contentInfo)
        return DER.sequence(DER.oid(OID.envelopedData), DER.context(0, enveloped))
    }

    public static func recipients(of data: Data) throws -> [(issuerDER: Data, serial: Data)] {
        try envelopedParts(data).recipients.compactMap { r in
            guard let sid = try? r.child(1), sid.tag == 0x30, sid.children.count == 2 else { return nil }
            return (sid.children[0].raw, sid.children[1].content)
        }
    }

    private static func envelopedParts(_ data: Data) throws -> (recipients: [ASN1], content: ASN1) {
        let root = try ASN1.parse(data)
        guard try root.child(0).oid == OID.envelopedData else { throw SemnaError.malformedFile("not an encrypted CMS file") }
        let env = try root.child(1).child(0)
        var i = 1
        if try env.child(i).tag == 0xA0 { i += 1 }
        let recipients = try env.child(i).children
        return (recipients, try env.child(i + 1))
    }

    public static func openEnvelope(_ data: Data, signer: TokenSigner) throws -> Data {
        let parts = try envelopedParts(data)
        let cert = signer.certificate
        let mine = parts.recipients.first { r in
            guard let sid = try? r.child(1), sid.children.count == 2 else { return false }
            return sid.children[0].raw == cert.issuerDER && sid.children[1].content == cert.serialDER
        }
        guard let mine else { throw SemnaError.notARecipient }
        var key = try signer.decrypt(try mine.child(3).octets)
        defer { key.wipe() }
        let alg = try parts.content.child(1)
        guard let oid = try alg.child(0).oid else { throw SemnaError.malformedFile("cipher") }
        guard parts.content.children.count > 2 else { throw SemnaError.malformedFile("no encrypted content") }
        guard [OID.aes128CBC, OID.aes192CBC, OID.aes256CBC].contains(oid) else {
            // Older files. These are only ever read here, and never created.
            let holder = try parts.content.child(2)
            let cipher = holder.children.isEmpty ? holder.content : holder.children.reduce(into: Data()) { $0.append($1.content) }
            guard let plain = try LegacyCipher.decryptContent(oid: oid, parameters: try alg.child(1), key: key, input: cipher) else {
                throw SemnaError.malformedFile("decryption failed")
            }
            return plain
        }
        let iv = try alg.child(1).content
        guard let plain = AES.cbc(encrypt: false, key: key, iv: iv, input: try parts.content.child(2).octets) else {
            throw SemnaError.malformedFile("decryption failed")
        }
        return plain
    }
}
