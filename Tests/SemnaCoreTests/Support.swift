import CoreGraphics
import Foundation
@testable import SemnaCore

/// A disposable PKI on disk plus a TokenManager wired to the mock driver.
enum Fixture {
    static let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    static let work: URL = {
        let u = root.appendingPathComponent("interop/work")
        try? FileManager.default.createDirectory(at: u, withIntermediateDirectories: true)
        return u
    }()
    static let mockDriver: String = {
        let candidates = [".build/out/Products/Debug/libMockToken.dylib", ".build/arm64-apple-macosx/debug/libMockToken.dylib", ".build/debug/libMockToken.dylib"]
        return candidates.map { root.appendingPathComponent($0).path }.first { FileManager.default.fileExists(atPath: $0) }
            ?? { fatalError("Run scripts/test.sh, which builds the MockToken product first") }()
    }()

    @discardableResult
    static func run(_ args: [String], in dir: URL) throws -> String {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/usr/bin/env")
        p.arguments = args
        p.currentDirectoryURL = dir
        p.environment = ["PATH": "/opt/homebrew/bin:/usr/bin:/bin"]
        let out = Pipe()
        p.standardOutput = out
        p.standardError = out
        try p.run()
        let data = out.fileHandleForReading.readDataToEndOfFile()
        p.waitUntilExit()
        let text = String(decoding: data, as: UTF8.self)
        guard p.terminationStatus == 0 else { throw SemnaError.io("\(args.joined(separator: " ")) failed: \(text)") }
        return text
    }

    /// Test CA and leaf. The name carries Romanian diacritics on purpose.
    static let pki: (dir: URL, leaf: Certificate, ca: Certificate) = {
        let d = work.appendingPathComponent("pki")
        let fm = FileManager.default
        if !fm.fileExists(atPath: d.appendingPathComponent("key.der").path) {
            try! fm.createDirectory(at: d, withIntermediateDirectories: true)
            try! """
            [leaf]
            keyUsage=critical,digitalSignature,nonRepudiation,keyEncipherment
            extendedKeyUsage=critical,timeStamping
            authorityInfoAccess=OCSP;URI:http://ocsp.test.invalid/ocsp
            crlDistributionPoints=URI:http://crl.test.invalid/ca.crl
            subjectKeyIdentifier=hash
            authorityKeyIdentifier=keyid
            [ca]
            basicConstraints=critical,CA:true
            keyUsage=critical,keyCertSign,cRLSign
            subjectKeyIdentifier=hash
            """.write(to: d.appendingPathComponent("ext.cnf"), atomically: true, encoding: .utf8)
            try! run(["openssl", "req", "-x509", "-newkey", "rsa:2048", "-nodes", "-keyout", "ca.key", "-out", "ca.pem", "-days", "3650", "-subj", "/C=MD/O=Semna Tests/CN=Semna Test Root", "-extensions", "ca", "-config", "/dev/stdin"].prefix(0) + ["openssl", "genrsa", "-out", "ca.key", "2048"], in: d)
            try! run(["openssl", "req", "-new", "-key", "ca.key", "-out", "ca.csr", "-subj", "/C=MD/O=Semna Tests/CN=Semna Test Root"], in: d)
            try! run(["openssl", "x509", "-req", "-in", "ca.csr", "-signkey", "ca.key", "-out", "ca.pem", "-days", "3650", "-extfile", "ext.cnf", "-extensions", "ca"], in: d)
            try! run(["openssl", "genrsa", "-out", "leaf.key", "2048"], in: d)
            try! run(["openssl", "req", "-new", "-utf8", "-key", "leaf.key", "-out", "leaf.csr", "-subj", "/C=MD/O=Întreprinderea Test/CN=Ștefan Țurcanu/serialNumber=2001001001001"], in: d)
            try! run(["openssl", "x509", "-req", "-in", "leaf.csr", "-CA", "ca.pem", "-CAkey", "ca.key", "-CAcreateserial", "-out", "leaf.pem", "-days", "825", "-sha256", "-extfile", "ext.cnf", "-extensions", "leaf"], in: d)
            try! run(["openssl", "x509", "-in", "leaf.pem", "-outform", "DER", "-out", "cert.der"], in: d)
            try! run(["openssl", "x509", "-in", "ca.pem", "-outform", "DER", "-out", "ca.der"], in: d)
            try! run(["openssl", "rsa", "-in", "leaf.key", "-traditional", "-outform", "DER", "-out", "key.der"], in: d)
            // A small certificate authority database, for real OCSP answers and CRLs from OpenSSL.
            try! Data().write(to: d.appendingPathComponent("index-good.txt"))
            let serial = try! run(["openssl", "x509", "-in", "leaf.pem", "-noout", "-serial"], in: d).replacingOccurrences(of: "serial=", with: "").trimmingCharacters(in: .whitespacesAndNewlines)
            let subject = "/C=MD/O=Test/CN=Leaf"
            try! "V\t351231235959Z\t\t\(serial)\tunknown\t\(subject)\n".write(to: d.appendingPathComponent("index-good.txt"), atomically: true, encoding: .utf8)
            try! "R\t351231235959Z\t240101000000Z\t\(serial)\tunknown\t\(subject)\n".write(to: d.appendingPathComponent("index-revoked.txt"), atomically: true, encoding: .utf8)
            for kind in ["good", "revoked"] {
                try! """
                [ca]
                default_ca=d
                [d]
                database=index-\(kind).txt
                crlnumber=crlnumber-\(kind)
                certificate=ca.pem
                private_key=ca.key
                default_md=sha256
                default_crl_days=30
                """.write(to: d.appendingPathComponent("ca-\(kind).cnf"), atomically: true, encoding: .utf8)
                try! "01\n".write(to: d.appendingPathComponent("crlnumber-\(kind)"), atomically: true, encoding: .utf8)
                try! run(["openssl", "ca", "-config", "ca-\(kind).cnf", "-gencrl", "-out", "crl-\(kind).pem"], in: d)
                try! run(["openssl", "crl", "-in", "crl-\(kind).pem", "-outform", "DER", "-out", "crl-\(kind).der"], in: d)
            }
        }
        let leaf = try! Certificate(der: Data(contentsOf: d.appendingPathComponent("cert.der")))
        let ca = try! Certificate(der: Data(contentsOf: d.appendingPathComponent("ca.der")))
        return (d, leaf, ca)
    }()

    static var store: TrustStore { TrustStore(certificates: [pki.ca]) }

    /// Revocation services answered by OpenSSL over the fixture's CA database, with no network involved.
    static func collector(revoked: Bool = false, ocspWorks: Bool = true, crlWorks: Bool = true, calls: Box<[String]>? = nil) -> RevocationCollector {
        let d = pki.dir
        let kind = revoked ? "revoked" : "good"
        return RevocationCollector(store: store, fetchOCSP: { url, body in
            calls?.value = (calls?.value ?? []) + ["ocsp \(url.host ?? "")"]
            guard ocspWorks else { throw NetFetch.Failure.connection("down") }
            let name = UUID().uuidString
            let req = work.appendingPathComponent("\(name).req"), resp = work.appendingPathComponent("\(name).resp")
            try body.write(to: req)
            defer { try? FileManager.default.removeItem(at: req); try? FileManager.default.removeItem(at: resp) }
            try run(["openssl", "ocsp", "-index", "index-\(kind).txt", "-rsigner", "ca.pem", "-rkey", "ca.key", "-CA", "ca.pem", "-reqin", req.path, "-respout", resp.path], in: d)
            return try Data(contentsOf: resp)
        }, fetchCRL: { url in
            calls?.value = (calls?.value ?? []) + ["crl \(url.host ?? "")"]
            guard crlWorks else { throw NetFetch.Failure.connection("down") }
            return try Data(contentsOf: d.appendingPathComponent("crl-\(kind).der"))
        })
    }

    /// Fresh manager on the mock driver. The mock keeps PIN state per load, so tests reset through it.
    static func manager() -> (TokenManager, TokenSnapshot) {
        setenv("MOCK_TOKEN_DIR", pki.dir.path, 1)
        let m = TokenManager(drivers: [mockDriver])
        let scan = m.scan()
        guard let token = scan.tokens.first else { fatalError("mock token not found: \(scan.drivers)") }
        return (m, token)
    }

    static func ref(_ token: TokenSnapshot) -> TokenRef {
        let c = token.certificates[0]
        return TokenRef(driver: token.driver, slot: token.slot, objectID: c.objectID, certificateDER: c.certificate.der)
    }

    static func signer() throws -> (TokenManager, TokenSigner) {
        let (m, t) = manager()
        return (m, try m.signer(for: ref(t), pin: Data("1234".utf8)))
    }

    /// A two page PDF written by CoreGraphics, which uses a classic cross reference table.
    static func simplePDF(pages: Int = 2) -> Data {
        let out = NSMutableData()
        var box = CGRect(x: 0, y: 0, width: 595, height: 842)
        let ctx = CGContext(consumer: CGDataConsumer(data: out as CFMutableData)!, mediaBox: &box, nil)!
        for i in 0..<pages {
            ctx.beginPDFPage(nil)
            ctx.setFillColor(CGColor(srgbRed: 0.2, green: 0.3, blue: 0.7, alpha: 1))
            ctx.fill(CGRect(x: 72, y: 700 - CGFloat(i * 40), width: 300, height: 30))
            ctx.endPDFPage()
        }
        ctx.closePDF()
        return out as Data
    }

    /// Timestamp authority stand-in: a real RFC 3161 token signed with the test key.
    static func fakeTSA(signer: TokenSigner) -> (Data) throws -> Data {
        { message in try tsaToken(digest: HashAlgorithm.sha256.hash(message), nonce: Data([7]), signer: signer) }
    }

    static func tsaToken(digest messageDigest: Data, nonce: Data, signer: TokenSigner) throws -> Data {
        let imprint = DER.sequence(DER.sequence(DER.oid(OID.sha256), DER.null()), DER.octet(messageDigest))
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX"); f.timeZone = TimeZone(identifier: "UTC"); f.dateFormat = "yyyyMMddHHmmss'Z'"
        let tst = DER.sequence(DER.integer(1), DER.oid("1.2.3.4"), imprint, DER.integer(7), DER.tlv(0x18, Data(f.string(from: Date()).utf8)), DER.integer(unsigned: nonce))
        let digest = HashAlgorithm.sha256.hash(tst)
        let ct = DER.sequence(DER.oid(OID.contentType), DER.set([DER.oid(OID.tstInfo)]))
        let md = DER.sequence(DER.oid(OID.messageDigest), DER.set([DER.octet(digest)]))
        let attrs = DER.set([ct, md])
        let sig = try signer.signSHA(attrs, hash: .sha256)
        var implicit = attrs; implicit[implicit.startIndex] = 0xA0
        let alg = DER.sequence(DER.oid(OID.sha256), DER.null())
        let si = DER.sequence(DER.integer(1), DER.sequence(signer.certificate.issuerDER, DER.integer(unsigned: signer.certificate.serialDER)),
                              alg, implicit, DER.sequence(DER.oid(OID.rsaEncryption), DER.null()), DER.octet(sig))
        let encap = DER.sequence(DER.oid(OID.tstInfo), DER.context(0, DER.octet(tst)))
        let sd = DER.sequence(DER.integer(3), DER.set([alg]), encap, DER.context(0, signer.certificate.der), DER.set([si]))
        return DER.sequence(DER.oid(OID.signedData), DER.context(0, sd))
    }
}
