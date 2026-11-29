import CoreGraphics
import Foundation
import XCTest
@testable import SemnaCore

/// Deterministic random numbers, so a failure found by the fuzz tests can be replayed from its seed.
struct SplitMix64: RandomNumberGenerator {
    var state: UInt64
    init(seed: UInt64) { state = seed }
    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

/// Mutation-based fuzzing of every parser that reads untrusted input. Each case starts from real, valid inputs
/// and damages them in the ways that broke parsers before: flipped and inserted bytes, truncation, and numbers
/// replaced with negative, huge, non-finite or overflowing values.
///
/// A crash fails the whole run, which is the point. The default is a quick pass for every `swift test`; set
/// SEMNA_FUZZ_ITERATIONS (for example 20000) and SEMNA_FUZZ_SEED for a longer hunt.
enum Fuzz {
    static var iterations: Int { Int(ProcessInfo.processInfo.environment["SEMNA_FUZZ_ITERATIONS"] ?? "") ?? 150 }
    static var seed: UInt64 { UInt64(ProcessInfo.processInfo.environment["SEMNA_FUZZ_SEED"] ?? "") ?? 0x5E3A_2026 }

    static let hostileNumbers = ["-1", "0", "-0", "1e400", "-1e400", "nan", "inf", "9223372036854775807", "9223372036854775808",
                                 "-9223372036854775808", "99999999999999999999999999", "4294967295", "65536", "1.5", "2147483648"]
    static let hostileTokens = ["<<", ">>", "[", "]", "(", ")", "<", ">", "R", "obj", "endobj", "stream", "endstream", "xref", "trailer",
                                "startxref", "/Length", "/Prev", "/XRefStm", "/ObjStm", "/W", "/Index", "/Kids", "\\", "%", "\0"]

    static func mutate(_ input: Data, _ rng: inout SplitMix64, tokens: [String] = hostileTokens) -> Data {
        var d = [UInt8](input)
        let rounds = Int.random(in: 1...4, using: &rng)
        for _ in 0..<rounds {
            if d.isEmpty { d = [UInt8.random(in: 0...255, using: &rng)] }
            let at = Int.random(in: 0..<d.count, using: &rng)
            switch Int.random(in: 0..<9, using: &rng) {
            case 0: d[at] ^= UInt8(1 << Int.random(in: 0..<8, using: &rng))
            case 1: d[at] = UInt8.random(in: 0...255, using: &rng)
            case 2: d.insert(contentsOf: (0..<Int.random(in: 1...16, using: &rng)).map { _ in UInt8.random(in: 0...255, using: &rng) }, at: at)
            case 3: d.removeSubrange(at..<min(d.count, at + Int.random(in: 1...64, using: &rng)))
            case 4: d = Array(d.prefix(at))
            case 5:
                let end = min(d.count, at + Int.random(in: 1...256, using: &rng))
                d.insert(contentsOf: d[at..<end], at: Int.random(in: 0...d.count, using: &rng))
            case 6, 7:
                // Replace the run of digits (or the number) nearest `at` with a hostile number.
                var s = at
                while s < d.count, !(48...57).contains(d[s]) { s += 1 }
                guard s < d.count else { continue }
                var e = s
                while e < d.count, (48...57).contains(d[e]) || d[e] == UInt8(ascii: ".") { e += 1 }
                if s > 0, d[s - 1] == UInt8(ascii: "-") { s -= 1 }
                d.replaceSubrange(s..<e, with: Array(hostileNumbers.randomElement(using: &rng)!.utf8))
            default:
                d.insert(contentsOf: Array(tokens.randomElement(using: &rng)!.utf8), at: at)
            }
        }
        return Data(d)
    }

    /// DER-aware damage: rewrites a length byte so that it claims more, less, or an indefinite or long form.
    static func mutateDER(_ input: Data, _ rng: inout SplitMix64) -> Data {
        var d = [UInt8](input)
        guard d.count > 4 else { return mutate(input, &rng) }
        for _ in 0..<Int.random(in: 1...3, using: &rng) {
            let at = Int.random(in: 1..<d.count, using: &rng)
            switch Int.random(in: 0..<6, using: &rng) {
            case 0: d[at] = 0x80
            case 1: d[at] = 0x84; d.insert(contentsOf: [0x7F, 0xFF, 0xFF, 0xFF], at: min(at + 1, d.count))
            case 2: d[at] = 0x88; d.insert(contentsOf: [0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF], at: min(at + 1, d.count))
            case 3: d[at] = d[at] &+ UInt8.random(in: 1...8, using: &rng)
            case 4: d[at] = d[at] &- UInt8.random(in: 1...8, using: &rng)
            default: return mutate(Data(d), &rng)
            }
        }
        return Data(d)
    }

    /// Runs `body` for every mutation of every corpus entry, on a small stack like the app's background work.
    static func run(_ name: String, corpus: [Data], der: Bool = false, iterations: Int = Fuzz.iterations, _ body: @escaping (Data) -> Void) {
        // Each case gets its own stable stream (String.hashValue changes per run, so it is not used).
        let seedBase = seed ^ name.utf8.reduce(UInt64(5381)) { $0 &* 33 &+ UInt64($1) }
        onSmallStack {
            for (n, input) in corpus.enumerated() {
                body(input)
                var rng = SplitMix64(seed: seedBase &+ UInt64(n))
                for _ in 0..<iterations {
                    body(der && Bool.random(using: &rng) ? mutateDER(input, &rng) : mutate(input, &rng))
                }
            }
        }
    }
}

final class FuzzTests: XCTestCase {
    /// Valid signed material of every kind, made once with the mock token.
    static let material: (pdfs: [Data], xades: [Data], cades: [Data], envelope: Data, certificate: Data, tsaToken: Data) = {
        let (m, signer) = try! Fixture.signer()
        defer { m.shutdown() }
        let plain = Fixture.simplePDF()
        var stamp = PDFSignOptions(reason: "Semnătură", location: "Chișinău", rect: CGRect(x: 300, y: 40, width: 196, height: 56),
                                   stamp: StampContent(title: "T", signerName: "Ș", dateLine: "d", detailLine: "x", issuerLine: "i"))
        stamp.signingDate = Date()
        let signed = try! PDFSigner.sign(plain, signer: signer, chain: [Fixture.pki.ca], options: stamp, timestamp: Fixture.fakeTSA(signer: signer))
        let twice = try! PDFSigner.sign(signed, signer: signer, chain: [], options: PDFSignOptions(reason: "", location: ""))
        let objstm = FuzzTests.objectStreamPDF()
        let signedObjstm = try! PDFSigner.sign(objstm, signer: signer, chain: [], options: PDFSignOptions(reason: "", location: ""))
        var pdfs = [plain, signed, twice, objstm, signedObjstm]
        for name in ["fixture-objstm.pdf", "signed-objstm.pdf"] {
            if let d = try? Data(contentsOf: Fixture.work.appendingPathComponent(name)) { pdfs.append(d) }
        }
        let file = XAdESFile(name: "contract ș.txt", data: Data("text".utf8))
        let detached = try! XAdES.sign(files: [file], packaging: .detached, signer: signer, timestamp: Fixture.fakeTSA(signer: signer))
        let embedded = try! XAdES.sign(files: [file], packaging: .embedded, signer: signer)
        let cosigned = try! XAdES.sign(files: [file], packaging: .detached, signer: signer, existing: detached)
        let countered = try! XAdES.counterSign(cosigned, target: 0, signer: signer)
        let attached = try! CAdES.sign(Data("content".utf8), packaging: .attached, signer: signer, chain: [Fixture.pki.ca], timestamp: Fixture.fakeTSA(signer: signer))
        let detachedCMS = try! CAdES.sign(Data("content".utf8), packaging: .detached, signer: signer, chain: [])
        let envelope = try! CMS.envelop(Data("secret".utf8), recipient: signer.certificate)
        let token = try! Fixture.tsaToken(digest: HashAlgorithm.sha256.hash(Data("x".utf8)), nonce: Data([7]), signer: signer)
        return (pdfs, [detached, embedded, cosigned, countered], [attached, detachedCMS], envelope, signer.certificate.der, token)
    }()

    /// A PDF 1.5 file with a compressed cross reference stream (PNG Up predictor) and an object stream.
    static func objectStreamPDF() -> Data {
        var out = Data("%PDF-1.7\n%\u{E2}\u{E3}\u{CF}\u{D3}\n".utf8)
        let pageOffset = out.count
        out.append(Data("3 0 obj\n<</Type /Page /Parent 2 0 R /MediaBox [0 0 595 842]>>\nendobj\n".utf8))
        let inner = ["<</Type /Catalog /Pages 2 0 R>>", "<</Type /Pages /Kids [3 0 R] /Count 1>>"]
        var header = "", body = ""
        for (i, o) in inner.enumerated() { header += "\(i + 1) \(body.utf8.count) "; body += o + "\n" }
        let content = Data((header + "\n" + body).utf8)
        let first = (header + "\n").utf8.count
        let packed = try! Flate.deflate(content)
        let stmOffset = out.count
        out.append(Data("4 0 obj\n<</Type /ObjStm /N 2 /First \(first) /Filter /FlateDecode /Length \(packed.count)>>\nstream\n".utf8))
        out.append(packed)
        out.append(Data("\nendstream\nendobj\n".utf8))
        // Rows: type (1 byte), field 2 (2 bytes), field 3 (1 byte). Objects 0-5, the xref stream itself being 5.
        let xrefOffset = out.count
        let rows: [[UInt8]] = [
            [0, 0, 0, 255], [2, 0, 4, 0], [2, 0, 4, 1],
            [1, UInt8(pageOffset >> 8), UInt8(pageOffset & 0xFF), 0], [1, UInt8(stmOffset >> 8), UInt8(stmOffset & 0xFF), 0],
            [1, UInt8(xrefOffset >> 8), UInt8(xrefOffset & 0xFF), 0],
        ]
        var predicted = Data()
        var prev = [UInt8](repeating: 0, count: 4)
        for r in rows {
            predicted.append(2)
            for i in 0..<4 { predicted.append(r[i] &- prev[i]) }
            prev = r
        }
        let xref = try! Flate.deflate(predicted)
        out.append(Data("5 0 obj\n<</Type /XRef /Root 1 0 R /Size 6 /W [1 2 1] /Filter /FlateDecode /DecodeParms <</Predictor 12 /Columns 4>> /Length \(xref.count)>>\nstream\n".utf8))
        out.append(xref)
        out.append(Data("\nendstream\nendobj\nstartxref\n\(xrefOffset)\n%%EOF\n".utf8))
        return out
    }

    func testObjectStreamFixtureIsValid() throws {
        let file = try PDFFile(data: Self.objectStreamPDF())
        XCTAssertTrue(file.usesXRefStream)
        XCTAssertEqual(try file.page(at: 0).mediaBox, [0, 0, 595, 842])
    }

    func testPDFParsingAndVerification() {
        let store = Fixture.store
        Fuzz.run("pdf", corpus: Self.material.pdfs) { data in
            guard let file = try? PDFFile(data: data) else { return }
            _ = try? file.page(at: 0)
            _ = try? file.page(at: 1)
            _ = try? file.signatureFields()
            _ = file.size
            _ = try? PDFVerifier.verify(data, trust: store)
        }
    }

    func testPDFSigningOfDamagedDocuments() throws {
        let (m, signer) = try Fixture.signer()
        defer { m.shutdown() }
        let options = PDFSignOptions(reason: "r", location: "l", rect: CGRect(x: 10, y: 10, width: 196, height: 56),
                                     stamp: StampContent(title: "T", signerName: "S", dateLine: "d", detailLine: "x", issuerLine: "i"))
        let store = Fixture.store
        // Signing is slower, so fewer rounds; what matters is that a damaged document never crashes the signer.
        Fuzz.run("pdf-sign", corpus: Self.material.pdfs, iterations: max(10, Fuzz.iterations / 10)) { data in
            guard let out = try? PDFSigner.sign(data, signer: signer, chain: [], options: options) else { return }
            _ = try? PDFVerifier.verify(out, trust: store)
            _ = try? PDFLongTerm.add(to: out, collector: RevocationCollector(store: store, fetchOCSP: { _, _ in throw NetFetch.Failure.connection("offline") },
                                                                            fetchCRL: { _ in throw NetFetch.Failure.connection("offline") }))
        }
    }

    func testXAdESVerificationAndEditing() throws {
        let (m, signer) = try Fixture.signer()
        defer { m.shutdown() }
        let store = Fixture.store
        let tokens = ["<", ">", "</", "/>", "\"", "'", "&", "&amp;", "<!--", "-->", "<![CDATA[", "]]>", "<!DOCTYPE x>", "<?xml?>", "xmlns:ds=\"x\"",
                      "Id=\"a\"", "URI=\"#a\"", "URI=\"../../etc/passwd\"", "\0", "\u{FEFF}"]
        let files = ["contract ș.txt": Data("text".utf8)]
        Fuzz.run("xades", corpus: Self.material.xades) { data in
            var rng = SplitMix64(seed: UInt64(data.count))
            let input = Bool.random(using: &rng) ? Fuzz.mutate(data, &rng, tokens: tokens) : data
            _ = try? XAdES.verify(input, files: files, trust: store)
            _ = try? XAdES.externalFiles(in: input)
            _ = XAdES.looksLikeSignature(input)
            _ = try? XAdES.removeSignature(input, index: 1)
            if Int.random(in: 0..<8, using: &rng) == 0 {
                _ = try? XAdES.counterSign(input, target: 0, signer: signer)
                _ = try? XAdES.sign(files: [XAdESFile(name: "contract ș.txt", data: Data("text".utf8))], packaging: .detached, signer: signer, existing: input)
            }
        }
    }

    func testCMSAndCAdES() throws {
        let store = Fixture.store
        let (m, signer) = try Fixture.signer()
        defer { m.shutdown() }
        Fuzz.run("cades", corpus: Self.material.cades, der: true) { data in
            _ = try? CAdES.verify(data, detachedContent: Data("content".utf8), contentName: "c", trust: store)
            _ = try? CAdES.extractContent(data)
            _ = CAdES.looksLikeSignature(data)
        }
        Fuzz.run("envelope", corpus: [Self.material.envelope], der: true, iterations: max(20, Fuzz.iterations / 5)) { data in
            _ = try? CMS.recipients(of: data)
            _ = try? CMS.openEnvelope(data, signer: signer)
        }
        Fuzz.run("certificate", corpus: [Self.material.certificate], der: true) { data in
            guard let c = try? Certificate(der: data) else { return }
            _ = c.serialDecimal
            _ = c.subject.rfc2253
            _ = c.issuer.signatureText
            _ = c.daysUntilExpiry()
            _ = store.evaluate(c, at: Date())
        }
        Fuzz.run("timestamp", corpus: [Self.material.tsaToken], der: true) { data in
            _ = try? Timestamp.parseToken(data)
            _ = Timestamp.evaluate(data, covers: Data("x".utf8), store: store, checkRevocation: false)
            let reply = DER.sequence(DER.sequence(DER.integer(0)), data)
            _ = try? Timestamp.parseResponse(reply, digest: HashAlgorithm.sha256.hash(Data("x".utf8)), nonce: Data([7]))
        }
    }

    func testRevocationParsers() throws {
        let crl = try Data(contentsOf: Fixture.pki.dir.appendingPathComponent("crl-good.der"))
        let leaf = Fixture.pki.leaf, ca = Fixture.pki.ca
        Fuzz.run("crl", corpus: [crl], der: true) { data in
            _ = try? CRLCheck.parse(data, issuer: ca)
        }
        // A real OCSP answer from OpenSSL.
        var answer: Data?
        if let a = try? Fixture.collector().fetchOCSP(URL(string: "http://ocsp.test.invalid/")!, OCSP.request(for: leaf, issuer: ca)) { answer = a }
        guard let answer else { throw XCTSkip("openssl ocsp unavailable") }
        Fuzz.run("ocsp", corpus: [answer], der: true) { data in
            _ = try? OCSP.parse(data, for: leaf, issuer: ca, store: Fixture.store)
        }
    }

    func testRawASN1() {
        let corpus = [Self.material.certificate, Self.material.envelope] + Self.material.cades
        Fuzz.run("asn1", corpus: corpus, der: true) { data in
            guard let node = try? ASN1.parse(data) else { return }
            func walk(_ n: ASN1, _ depth: Int) {
                _ = n.oid; _ = n.string; _ = n.date; _ = n.octets
                if depth < 70 { n.children.forEach { walk($0, depth + 1) } }
            }
            walk(node, 0)
            _ = PDFVerifier.trimmedDER(data)
        }
    }

    func testPasswordFiles() throws {
        var corpus = [try PasswordCrypto.encrypt(Data("plain".utf8), password: "pw", keyBits: 128)]
        if let d = try? Data(contentsOf: Fixture.work.appendingPathComponent("password-moldsign.bin")) { corpus.append(d) }
        for name in ["legacy-envelope-des.p7m", "legacy-envelope-des3.p7m"] {
            if let d = try? Data(contentsOf: Fixture.work.appendingPathComponent(name)) { corpus.append(d) }
        }
        // The key derivation is deliberately slow (65537 rounds), so this runs few iterations.
        Fuzz.run("password", corpus: corpus, der: true, iterations: max(8, Fuzz.iterations / 20)) { data in
            _ = try? PasswordCrypto.decrypt(data, password: "pw")
        }
        // The legacy format's own parser, with a small round count so many mutations fit.
        let legacy = DER.sequence(
            DER.integer(0),
            DER.sequence(DER.oid(OID.data), DER.sequence(DER.oid(LegacyPasswordFile.sha3DES), DER.sequence(DER.octet(Data(repeating: 1, count: 8)), DER.integer(3))),
                         DER.context(0, constructed: false, Data(repeating: 9, count: 16))))
        Fuzz.run("legacy-password", corpus: [legacy], der: true) { data in
            _ = try? LegacyPasswordFile.decrypt(data, password: "pw")
        }
    }

    func testHTTPRequestParsingAndRouting() async throws {
        let leaf = Fixture.pki.leaf
        let bridge = BrowserBridge(expectedHosts: ["localhost:1"], allowed: { ["https://msign.gov.md"] }, certificates: { [(leaf, "M")] },
                                   approver: { _ in Data("S".utf8) }, consent: { _ in true })
        let json = try JSONSerialization.data(withJSONObject: ["data": Self.material.pdfs[0].base64EncodedString(), "signFormat": "PAdES",
                                                               "certificate": ["certificateBase64": leaf.der.base64EncodedString()]])
        let xml = Data("<SignDataInputModel><data>\(Data("challenge".utf8).base64EncodedString())</data><signFormat>XAdES</signFormat><certificate><certificateId>\(leaf.sha256.hex)</certificateId></certificate></SignDataInputModel>".utf8)
        func request(_ body: Data, type: String) -> Data {
            Data("POST /sign/data?x=1&y HTTP/1.1\r\nHost: localhost:1\r\nOrigin: https://msign.gov.md\r\nContent-Type: \(type)\r\nAccept: application/json;q=0.9, */*\r\nContent-Length: \(body.count)\r\n\r\n".utf8) + body
        }
        let corpus = [request(json, type: "application/json"), request(xml, type: "application/xml"),
                      Data("GET /certificates HTTP/1.1\r\nHost: localhost:1\r\nOrigin: https://msign.gov.md\r\n\r\n".utf8),
                      Data("GET /sign/data/PKCS11/abc/xml HTTP/1.1\r\nHost: localhost:1\r\nOrigin: https://msign.gov.md\r\n\r\n".utf8)]
        let requests = Box<[LinkRequest]>()
        requests.value = []
        Fuzz.run("http-request", corpus: corpus) { data in
            if let r = try? BrowserLinkServer.parse(data) { requests.value?.append(r) }
            _ = try? BrowserLinkServer.parseHead(data)
        }
        // Routing every request that parsed, a sample of them when the run is long.
        for r in (requests.value ?? []).prefix(2000) { _ = await bridge.handle(r) }
        _ = BrowserBridge.wantsJSON(accept: "application/json;q=nan, text/xml;q=1e400, */*;q=-1")
    }

    func testHTTPReplyParsing() {
        let corpus = [
            Data("HTTP/1.1 200 OK\r\nContent-Length: 5\r\nContent-Type: application/timestamp-reply\r\n\r\nhello".utf8),
            Data("HTTP/1.1 200 OK\r\nTransfer-Encoding: chunked\r\n\r\n5;ext=1\r\nhello\r\n3\r\nabc\r\n0\r\n\r\n".utf8),
            Data("HTTP/1.0 302 Found\r\nLocation: http://x/y\r\n\r\n".utf8),
        ]
        Fuzz.run("http-reply", corpus: corpus) { data in _ = try? PlainHTTP.parse(data) }
    }

    func testLinksFeedsAndIcons() throws {
        let links = ["semna://sign?file=/tmp/a.pdf&file=file:///tmp/b%20c.pdf", "semna:verify?file=%2Ftmp%2Fx.pdf", "semna://history", "SEMNA://sign?file=/dev/zero"]
        Fuzz.run("applink", corpus: links.map { Data($0.utf8) }) { data in
            guard let s = String(data: data, encoding: .utf8), let url = URL(string: s) else { return }
            _ = try? AppLink.parse(url)
        }
        let feed = Data(#"{"version":"1.1.0","url":"https://semna.md/#download","notes":{"en":"x","ro":"y"},"minimumSystem":"15.0","sha256":"ab"}"#.utf8)
        Fuzz.run("update-feed", corpus: [feed, Data(#"{"version":null,"url":null}"#.utf8)]) { data in
            _ = try? UpdateCheck.evaluate(data, current: "1.0.0")
            if let r = try? JSONDecoder().decode(LatestRelease.self, from: data) {
                _ = r.downloadURL
                _ = r.needsNewerSystem(than: ProcessInfo.processInfo.operatingSystemVersion)
                _ = r.semanticVersion?.short
            }
        }
        var rng = SplitMix64(seed: Fuzz.seed)
        for _ in 0..<(Fuzz.iterations * 10) {
            let alphabet = Array("0123456789.-+vV abc\u{0663}\u{FF11}")
            let s = String((0..<Int.random(in: 0...12, using: &rng)).map { _ in alphabet.randomElement(using: &rng)! })
            if let a = SemanticVersion(s), let b = SemanticVersion("1.0.0-rc.1") { _ = a < b; _ = a == b; _ = a.short }
        }
        let html = Data("<html><head><link rel=\"icon\" href=\"/a.png\" sizes=\"99999999999999999999x1\"><link rel='apple-touch-icon' href=//x.example/i.png></head></html>".utf8)
        Fuzz.run("icon-links", corpus: [html]) { data in
            _ = SiteIconFetcher.iconLinks(in: data, base: URL(string: "https://msign.gov.md/")!)
        }
        let png = try XCTUnwrap(SiteIconFetcher.normalize(Self.tinyPNG()))
        Fuzz.run("icon-image", corpus: [png], iterations: max(20, Fuzz.iterations / 3)) { data in
            _ = SiteIconFetcher.normalize(data)
        }
        Fuzz.run("allowed-site", corpus: ["msign.gov.md", "https://a.b:8443", "https://user@x.md"].map { Data($0.utf8) }) { data in
            _ = AllowedSites.normalize(String(decoding: data, as: UTF8.self))
        }
    }

    static func tinyPNG() -> Data {
        let ctx = CGContext(data: nil, width: 8, height: 8, bitsPerComponent: 8, bytesPerRow: 32, space: CGColorSpaceCreateDeviceRGB(),
                            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        ctx.setFillColor(CGColor(srgbRed: 1, green: 0, blue: 0, alpha: 1))
        ctx.fill(CGRect(x: 0, y: 0, width: 8, height: 8))
        let out = NSMutableData()
        let dest = CGImageDestinationCreateWithData(out, "public.png" as CFString, 1, nil)!
        CGImageDestinationAddImage(dest, ctx.makeImage()!, nil)
        CGImageDestinationFinalize(dest)
        return out as Data
    }
}
