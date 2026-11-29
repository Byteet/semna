import Foundation

/// Revocation evidence for one certificate, already checked. Only proof of a good status is ever returned.
public struct RevocationEvidence: Sendable {
    public struct OCSP: Sendable { public let der: Data; public let producedAt: Date; public let responderNameDER: Data?; public let responderKeyHash: Data? }
    public struct CRL: Sendable { public let der: Data; public let issuerDER: Data; public let issuer: DistinguishedName; public let thisUpdate: Date; public let number: String? }
    public var ocsp: [OCSP] = []
    public var crl: [CRL] = []
    public var isEmpty: Bool { ocsp.isEmpty && crl.isEmpty }
}

/// Fetches and checks OCSP responses and CRLs. Their contents are signed, so plain http is safe for them, and it is
/// the only transport most certificate authorities publish.
public struct RevocationCollector: @unchecked Sendable {
    public typealias OCSPFetch = (URL, Data) throws -> Data
    public typealias CRLFetch = (URL) throws -> Data

    let store: TrustStore
    let fetchOCSP: OCSPFetch
    let fetchCRL: CRLFetch
    /// Addresses come from certificates, so they are only followed for certificates that chain to the trust list.
    let extra: [Certificate]

    public init(store: TrustStore = .moldova, extra: [Certificate] = [],
                fetchOCSP: @escaping OCSPFetch = { url, body in
                    let r = try NetFetch.send(url: url, body: body, headers: ["Content-Type": "application/ocsp-request", "Accept": "application/ocsp-response"], timeout: 8, limit: 1 << 20)
                    guard r.status == 200 else { throw NetFetch.Failure.invalid("HTTP \(r.status)") }
                    return r.body
                },
                fetchCRL: @escaping CRLFetch = { try NetFetch.get($0, timeout: 12) }) {
        self.store = store; self.extra = extra; self.fetchOCSP = fetchOCSP; self.fetchCRL = fetchCRL
    }

    /// Issuer of a certificate, from the trust list or the signature's own certificates.
    func issuer(of c: Certificate) -> Certificate? {
        (store.certificates + extra).first { $0.subjectDER == c.issuerDER && $0.der != c.der }
    }

    /// The certificate and its issuers up to, but not including, a self-signed root.
    func path(for leaf: Certificate) -> [Certificate] {
        var out = [leaf]
        var current = leaf
        while out.count < 8, current.issuerDER != current.subjectDER, let next = issuer(of: current), next.issuerDER != next.subjectDER, !out.contains(next) {
            out.append(next)
            current = next
        }
        return out
    }

    public func collect(for certificate: Certificate) throws -> RevocationEvidence {
        var evidence = RevocationEvidence()
        guard certificate.issuerDER != certificate.subjectDER, let issuer = issuer(of: certificate),
              case .trusted = store.evaluate(certificate, at: certificate.notBefore.addingTimeInterval(60), intermediates: extra) else { return evidence }
        if let address = certificate.ocspURL, let url = URL(string: address), let body = try? OCSP.request(for: certificate, issuer: issuer),
           let reply = try? fetchOCSP(url, body), let result = try? OCSP.parse(reply, for: certificate, issuer: issuer, store: store) {
            switch result.status {
            case .good: evidence.ocsp.append(result.evidence)
            case .revoked(let when): throw SemnaError.certificateRevoked(certificate.displayName + (when.map { " (\($0))" } ?? ""))
            case .unknown: break
            }
        }
        for address in certificate.crlURLs {
            guard let url = URL(string: address), let data = try? fetchCRL(url), let crl = try? CRLCheck.parse(data, issuer: issuer) else { continue }
            if crl.revokedSerials.contains(CRLCheck.normalise(certificate.serialDER)) { throw SemnaError.certificateRevoked(certificate.displayName) }
            evidence.crl.append(crl.evidence)
            break
        }
        return evidence
    }
}

enum OCSP {
    enum Status { case good, revoked(Date?), unknown }

    static func certID(for c: Certificate, issuer: Certificate) -> Data {
        // SHA-1 here only names the certificate, and it is what responders are required to understand.
        DER.sequence(
            DER.sequence(DER.oid(OID.sha1), DER.null()),
            DER.octet(HashAlgorithm.sha1.hash(c.issuerDER)),
            DER.octet(HashAlgorithm.sha1.hash(issuer.publicKeyBits)),
            DER.integer(unsigned: c.serialDER))
    }

    static func request(for c: Certificate, issuer: Certificate) throws -> Data {
        DER.sequence(DER.sequence(DER.sequence(DER.sequence(certID(for: c, issuer: issuer)))))
    }

    static func parse(_ der: Data, for c: Certificate, issuer: Certificate, store: TrustStore) throws -> (status: Status, evidence: RevocationEvidence.OCSP) {
        let root = try ASN1.parse(der)
        guard root.children.first?.content == Data([0]), let bytes = root.children.last, bytes.tag == 0xA0 else { throw SemnaError.malformedFile("OCSP status") }
        let basic = try ASN1.parse(try bytes.child(0).child(1).octets)
        let tbs = try basic.child(0)
        var i = 0
        if try tbs.child(0).tag == 0xA0 { i = 1 }
        let responder = try tbs.child(i)
        guard let producedAt = try tbs.child(i + 1).date else { throw SemnaError.malformedFile("OCSP time") }
        guard let algorithm = SignatureAlgorithm(cms: try basic.child(1), digest: .sha256) else { throw SemnaError.malformedFile("OCSP algorithm") }
        let signature = try basic.child(2).content.dropFirst()
        let certs = basic.children.first { $0.tag == 0xA0 }?.children.first?.children.compactMap { try? Certificate(der: $0.raw) } ?? []
        // The issuer itself may answer, or a responder it authorised, or one on the trust list.
        let candidates = [issuer] + certs
        guard let signer = candidates.first(where: { $0.verify(signature: Data(signature), over: tbs.raw, algorithm: algorithm) }) else { throw SemnaError.malformedFile("OCSP signature") }
        if signer.der != issuer.der {
            let onList = store.certificates.contains(signer)
            let authorised = signer.allowsOCSPSigning && signer.issuerDER == issuer.subjectDER
            let chains: Bool
            if case .trusted = store.evaluate(signer, at: producedAt, intermediates: certs) { chains = true } else { chains = false }
            guard onList || (authorised && chains) else { throw SemnaError.malformedFile("OCSP responder not trusted") }
        }
        let wanted = certID(for: c, issuer: issuer)
        for single in try tbs.child(i + 2).children where try single.child(0).raw == wanted {
            let state = try single.child(1)
            let status: Status
            switch state.tag {
            case 0x80: status = .good
            case 0xA1: status = .revoked(state.children.first?.date)
            default: status = .unknown
            }
            let evidence = RevocationEvidence.OCSP(der: der, producedAt: producedAt,
                                                   responderNameDER: responder.tag == 0xA1 ? responder.children.first?.raw : nil,
                                                   responderKeyHash: responder.tag == 0xA2 ? responder.children.first?.content : nil)
            return (status, evidence)
        }
        throw SemnaError.malformedFile("OCSP has no answer for this certificate")
    }
}

enum CRLCheck {
    struct Parsed { let revokedSerials: Set<Data>; let evidence: RevocationEvidence.CRL }

    static func normalise(_ serial: Data) -> Data {
        var b = [UInt8](serial)
        while b.count > 1, b[0] == 0 { b.removeFirst() }
        return Data(b)
    }

    static func parse(_ data: Data, issuer: Certificate) throws -> Parsed {
        var der = data
        if data.first != 0x30, let text = String(data: data, encoding: .ascii), text.contains("BEGIN X509 CRL") {
            let lines = text.components(separatedBy: .newlines).filter { !$0.hasPrefix("-----") }.joined()
            der = Data(base64Encoded: lines) ?? data
        }
        let root = try ASN1.parse(der)
        let tbs = try root.child(0)
        guard let algorithm = SignatureAlgorithm(cms: try root.child(1), digest: .sha256) else { throw SemnaError.malformedFile("CRL algorithm") }
        guard issuer.verify(signature: Data(try root.child(2).content.dropFirst()), over: tbs.raw, algorithm: algorithm) else { throw SemnaError.malformedFile("CRL signature") }
        var i = 0
        if try tbs.child(0).tag == 0x02 { i = 1 }
        let issuerNode = try tbs.child(i + 1)
        guard issuerNode.raw == issuer.subjectDER, let thisUpdate = try tbs.child(i + 2).date else { throw SemnaError.malformedFile("CRL issuer") }
        var revoked = Set<Data>()
        var number: String?
        for node in tbs.children.dropFirst(i + 3) {
            if node.tag == 0x30 {
                // nextUpdate is a time, so only a SEQUENCE here can be the revoked list.
                for entry in node.children { if let s = entry.children.first?.content { revoked.insert(normalise(s)) } }
            } else if node.tag == 0xA0 {
                for ext in node.children.first?.children ?? [] where ext.children.first?.oid == "2.5.29.20" {
                    if let inner = try? ASN1.parse(ext.children.last?.content ?? Data()) { number = Certificate.decimal(inner.content) }
                }
            }
        }
        return Parsed(revokedSerials: revoked, evidence: RevocationEvidence.CRL(der: der, issuerDER: issuerNode.raw, issuer: DistinguishedName(node: issuerNode), thisUpdate: thisUpdate, number: number))
    }
}

/// PAdES long-term validation: stores the certificates and revocation data in the document, in a further
/// incremental update, so the signature can still be checked after those services are gone.
public enum PDFLongTerm {
    public struct Outcome: Sendable {
        public let data: Data
        public let ocspCount: Int
        public let crlCount: Int
        public var added: Bool { ocspCount + crlCount > 0 }
    }

    public static func add(to input: Data, collector: RevocationCollector) throws -> Outcome {
        let file = try PDFFile(data: input)
        var ocsp: [Data] = [], crl: [Data] = [], certificates: [Data] = []
        var vriEntries: [(key: String, ocsp: [Data], crl: [Data])] = []
        // Only the signature just added. Someone who signed earlier and was revoked since must not stop you signing,
        // and what earlier signatures stored stays in the document.
        let values = try file.signatureFields().compactMap { try file.resolve($0["V"])?.dictValue }
        func end(_ v: PDFDict) -> Int {
            let range = (try? file.resolve(v["ByteRange"])?.arrayValue)?.compactMap(\.intValue) ?? []
            // Earlier signatures in the file are untrusted input, and their numbers could overflow the sum.
            guard range.count == 4 else { return 0 }
            let (sum, overflow) = range[2].addingReportingOverflow(range[3])
            return overflow ? 0 : sum
        }
        for v in values.max(by: { end($0) < end($1) }).map({ [$0] }) ?? [] {
            guard let raw = v["Contents"]?.stringBytes,
                  let contents = PDFVerifier.decodeHexString(raw), let parsed = try? CMS.parseSignedData(PDFVerifier.trimmedDER(contents)) else { continue }
            var subjects = RevocationCollector(store: collector.store, extra: parsed.certificates, fetchOCSP: collector.fetchOCSP, fetchCRL: collector.fetchCRL)
                .path(for: parsed.signer)
            var localExtra = parsed.certificates
            if let token = parsed.timestampToken, let info = try? Timestamp.parseToken(token) {
                localExtra += info.signature.certificates
                subjects += RevocationCollector(store: collector.store, extra: info.signature.certificates, fetchOCSP: collector.fetchOCSP, fetchCRL: collector.fetchCRL)
                    .path(for: info.signature.signer)
            }
            let scoped = RevocationCollector(store: collector.store, extra: localExtra, fetchOCSP: collector.fetchOCSP, fetchCRL: collector.fetchCRL)
            var sigOCSP: [Data] = [], sigCRL: [Data] = []
            var seen = Set<Data>()
            for certificate in subjects where seen.insert(certificate.der).inserted {
                let evidence = try scoped.collect(for: certificate)
                sigOCSP += evidence.ocsp.map(\.der)
                sigCRL += evidence.crl.map(\.der)
                certificates.append(certificate.der)
                if let issuer = scoped.issuer(of: certificate) { certificates.append(issuer.der) }
            }
            ocsp += sigOCSP
            crl += sigCRL
            if !sigOCSP.isEmpty || !sigCRL.isEmpty {
                vriEntries.append((HashAlgorithm.sha1.hash(contents).hex.uppercased(), sigOCSP, sigCRL))
            }
        }
        guard !vriEntries.isEmpty else { return Outcome(data: input, ocspCount: 0, crlCount: 0) }

        let catalog = try file.catalog()
        var out = input
        if out.last != 10 { out.append(10) }
        var written: [(number: Int, gen: Int, offset: Int)] = []
        var next = file.size
        var numbers: [Data: Int] = [:]
        func stream(_ data: Data) throws -> PDFObject {
            if let n = numbers[data] { return .ref(n, 0) }
            let n = next
            next += 1
            numbers[data] = n
            let deflated = try Flate.deflate(data)
            written.append((n, 0, out.count))
            out.append(contentsOf: "\(n) 0 obj\n".utf8)
            PDFDict([("Filter", .name("FlateDecode")), ("Length", .number("\(deflated.count)"))]).serialize(into: &out)
            out.append(contentsOf: "\nstream\n".utf8)
            out.append(deflated)
            out.append(contentsOf: "\nendstream\nendobj\n".utf8)
            return .ref(n, 0)
        }

        // Later signatures keep what earlier ones already stored.
        let previous = try file.resolve(catalog.dict["DSS"])?.dictValue
        var ocspRefs = try file.resolve(previous?["OCSPs"])?.arrayValue ?? []
        var crlRefs = try file.resolve(previous?["CRLs"])?.arrayValue ?? []
        var certRefs = try file.resolve(previous?["Certs"])?.arrayValue ?? []
        var vri = try file.resolve(previous?["VRI"])?.dictValue ?? PDFDict()
        for data in ocsp { let r = try stream(data); if !ocspRefs.contains(r) { ocspRefs.append(r) } }
        for data in crl { let r = try stream(data); if !crlRefs.contains(r) { crlRefs.append(r) } }
        for data in certificates { let r = try stream(data); if !certRefs.contains(r) { certRefs.append(r) } }
        for entry in vriEntries {
            var d = PDFDict()
            if !entry.ocsp.isEmpty { d["OCSP"] = .array(try entry.ocsp.map(stream)) }
            if !entry.crl.isEmpty { d["CRL"] = .array(try entry.crl.map(stream)) }
            vri[entry.key] = .dict(d)
        }
        var dss = PDFDict([("Type", .name("DSS")), ("VRI", .dict(vri))])
        if !ocspRefs.isEmpty { dss["OCSPs"] = .array(ocspRefs) }
        if !crlRefs.isEmpty { dss["CRLs"] = .array(crlRefs) }
        if !certRefs.isEmpty { dss["Certs"] = .array(certRefs) }
        let dssNumber = next
        next += 1
        written.append((dssNumber, 0, out.count))
        out.append(contentsOf: "\(dssNumber) 0 obj\n".utf8)
        dss.serialize(into: &out)
        out.append(contentsOf: "\nendobj\n".utf8)
        var updated = catalog.dict
        updated["DSS"] = .ref(dssNumber, 0)
        var generation = 0
        if case .offset(_, let g)? = file.entries[catalog.ref] { generation = g }
        written.append((catalog.ref, generation, out.count))
        out.append(contentsOf: "\(catalog.ref) \(generation) obj\n".utf8)
        updated.serialize(into: &out)
        out.append(contentsOf: "\nendobj\n".utf8)
        PDFSigner.writeCrossReference(to: &out, file: file, written: &written, nextNumber: &next)
        return Outcome(data: out, ocspCount: Set(ocsp).count, crlCount: Set(crl).count)
    }
}
