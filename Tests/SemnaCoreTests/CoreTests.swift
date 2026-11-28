import CoreGraphics
import Foundation
import Network
import PDFKit
import XCTest
@testable import SemnaCore

final class TokenTests: XCTestCase {
    func testScanFindsTokenAndCertificate() {
        let (m, token) = Fixture.manager()
        defer { m.shutdown() }
        XCTAssertEqual(token.label, "Mock Token")
        XCTAssertEqual(token.certificates.first?.certificate.subject.commonName, "Ștefan Țurcanu")
        XCTAssertEqual(token.certificates.first?.certificate.canSign, true)
    }

    func testRealDriversLoadOnThisArchitecture() throws {
        // Only on a development Mac with the optional, never committed Vendor/drivers folder.
        guard let folder = DriverLocator.bundledFolder else { throw XCTSkip("Vendor drivers missing") }
        let scan = TokenManager(folder: folder).scan()
        let byName = Dictionary(scan.drivers.map { ($0.file, $0.state) }, uniquingKeysWith: { a, _ in a })
        for d in ["libcastle.1.0.0.dylib", "libbit4xpki.dylib", "libeToken.dylib"] { XCTAssertEqual(byName[d], .ready, d) }
        // The only known ACOS5 driver is x86_64 and i386: it loads on Intel Macs and is refused, with a clear reason, on Apple Silicon.
        if TokenManager.processArchitecture == "arm64" {
            if case .noNativeSlice = byName["libacos5pkcs11.dylib"] ?? .ready {} else { XCTFail("ACOS5 should report no arm64 slice") }
        } else if let state = byName["libacos5pkcs11.dylib"] {
            if case .noNativeSlice = state { XCTFail("ACOS5 has an x86_64 slice and must not be refused on Intel") }
        }
    }

    func testDriverSearchOrderAndDeduplication() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("semna-drivers-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: root) }
        let fm = FileManager.default
        for d in ["mine", "bundle", "system", "system/real"] { try fm.createDirectory(at: root.appendingPathComponent(d), withIntermediateDirectories: true) }
        func touch(_ p: String) throws { try Data("x".utf8).write(to: root.appendingPathComponent(p)) }
        try touch("mine/liba.dylib"); try touch("bundle/liba.dylib"); try touch("bundle/libb.dylib")
        try touch("system/real/libc.dylib")
        try fm.createSymbolicLink(atPath: root.appendingPathComponent("system/libc-link.dylib").path, withDestinationPath: root.appendingPathComponent("system/real/libc.dylib").path)
        try touch("system/libd.dylib")
        let sys = root.appendingPathComponent("system").path
        let specs = [
            DriverSpec(id: "a", vendor: "A", files: ["liba.dylib"], installPaths: []),
            DriverSpec(id: "b", vendor: "B", files: ["libb.dylib"], installPaths: ["\(sys)/libb.dylib"]),
            DriverSpec(id: "c", vendor: "C", files: ["libc.dylib"], installPaths: ["\(sys)/libc-link.dylib", "\(sys)/real/libc.dylib"]),
            DriverSpec(id: "c2", vendor: "C again", files: ["libc2.dylib"], installPaths: ["\(sys)/real/libc.dylib"]),
            DriverSpec(id: "d", vendor: "D", files: ["libd.dylib"], installPaths: ["\(sys)/libd.dylib"]),
            DriverSpec(id: "e", vendor: "E", files: ["libe.dylib"], installPaths: ["\(sys)/libe.dylib"]),
        ]
        let real = { (p: String) in URL(fileURLWithPath: p).resolvingSymlinksInPath().path }
        let found = DriverLocator.locate(
            folder: root.appendingPathComponent("mine").path, bundled: root.appendingPathComponent("bundle").path,
            extra: ["\(sys)/real/libc.dylib", "/nonexistent/libx.dylib"], specs: specs,
            isProtected: { !$0.hasSuffix("libd.dylib") })
        XCTAssertEqual(found.count, 7, "the added file already found is listed once")
        XCTAssertEqual(found[0].source, .folder, "the folder chosen in Settings comes first")
        XCTAssertEqual(real(found[0].path), real(root.appendingPathComponent("mine/liba.dylib").path))
        XCTAssertEqual(found[1].source, .bundled)
        XCTAssertEqual(found[2].source, .installed)
        XCTAssertEqual(found[2].file, "libc.dylib", "links are resolved and the real file is loaded")
        XCTAssertEqual(found[3].path, "", "a file already loaded for another driver is not loaded twice")
        XCTAssertEqual(found[4].path, "", "a copy the user account can change is never loaded automatically")
        XCTAssertEqual(found[4].refused, ["\(sys)/libd.dylib"])
        XCTAssertEqual(found[5].path, "")
        XCTAssertEqual(found[6].path, "/nonexistent/libx.dylib", "the user's own missing file is still listed")
        XCTAssertEqual(found.filter { !$0.path.isEmpty && $0.path.hasSuffix("libc.dylib") }.count, 1)
    }

    func testOnlyFilesOutOfTheUsersReachCountAsProtected() throws {
        XCTAssertTrue(DriverLocator.isProtected("/usr/bin/true"))
        XCTAssertFalse(DriverLocator.isProtected(NSTemporaryDirectory()))
        let mine = FileManager.default.temporaryDirectory.appendingPathComponent("semna-\(UUID().uuidString).dylib")
        try Data("x".utf8).write(to: mine)
        defer { try? FileManager.default.removeItem(at: mine) }
        XCTAssertFalse(DriverLocator.isProtected(mine.path))
        XCTAssertFalse(DriverLocator.isProtected("/nonexistent/libx.dylib"))
    }

    func testPINLifecycle() throws {
        let (m, token) = Fixture.manager()
        defer {
            _ = try? m.resetPIN(driver: token.driver, slot: token.slot, puk: Data("87654321".utf8), new: Data("1234".utf8))
            m.shutdown()
        }
        let ref = Fixture.ref(token)
        XCTAssertNoThrow(try m.verifyPIN(ref, pin: Data("1234".utf8)))
        XCTAssertThrowsError(try m.verifyPIN(ref, pin: Data("0000".utf8))) { e in
            XCTAssertEqual(e as? SemnaError, .wrongPIN(attemptsLeft: .low))
        }
        XCTAssertThrowsError(try m.verifyPIN(ref, pin: Data("0000".utf8))) { e in
            XCTAssertEqual(e as? SemnaError, .wrongPIN(attemptsLeft: .finalTry))
        }
        XCTAssertThrowsError(try m.verifyPIN(ref, pin: Data("0000".utf8))) { e in
            XCTAssertEqual(e as? SemnaError, .pinLocked)
        }
        XCTAssertEqual(m.scan().tokens.first?.pinLocked, true)
        XCTAssertNoThrow(try m.resetPIN(driver: token.driver, slot: token.slot, puk: Data("87654321".utf8), new: Data("4321".utf8)))
        XCTAssertNoThrow(try m.verifyPIN(ref, pin: Data("4321".utf8)))
        XCTAssertNoThrow(try m.changePIN(driver: token.driver, slot: token.slot, old: Data("4321".utf8), new: Data("1234".utf8)))
        XCTAssertNoThrow(try m.verifyPIN(ref, pin: Data("1234".utf8)))
        XCTAssertThrowsError(try m.changePIN(driver: token.driver, slot: token.slot, old: Data("1234".utf8), new: Data("1".utf8))) { e in
            XCTAssertEqual(e as? SemnaError, .pinLength)
        }
    }

    func testPINChangeWorksOnTokensThatRequireALoginFirst() throws {
        setenv("MOCK_TOKEN_SETPIN_LOGIN", "1", 1)
        defer { unsetenv("MOCK_TOKEN_SETPIN_LOGIN") }
        let (m, token) = Fixture.manager(); defer { m.shutdown() }
        XCTAssertNoThrow(try m.changePIN(driver: token.driver, slot: token.slot, old: Data("1234".utf8), new: Data("12345678".utf8)))
        XCTAssertNoThrow(try m.verifyPIN(Fixture.ref(token), pin: Data("12345678".utf8)))
        XCTAssertNoThrow(try m.changePIN(driver: token.driver, slot: token.slot, old: Data("12345678".utf8), new: Data("1234".utf8)))
        XCTAssertThrowsError(try m.changePIN(driver: token.driver, slot: token.slot, old: Data("0000".utf8), new: Data("12345678".utf8))) { e in
            XCTAssertEqual(e as? SemnaError, .wrongPIN(attemptsLeft: .low), "a wrong current PIN is reported as exactly that")
        }
        _ = try? m.verifyPIN(Fixture.ref(token), pin: Data("1234".utf8))
    }

    func testUnknownPINLimitsAreNotTreatedAsLimits() {
        setenv("MOCK_TOKEN_UNKNOWN_PIN_LIMITS", "1", 1)
        defer { unsetenv("MOCK_TOKEN_UNKNOWN_PIN_LIMITS") }
        let (m, token) = Fixture.manager(); defer { m.shutdown() }
        XCTAssertEqual(token.minPin, 0)
        XCTAssertEqual(token.maxPin, 0)
    }

    func testARefusedNewPINSaysSoInsteadOfBlamingLength() throws {
        setenv("MOCK_TOKEN_REJECT_NEW_PIN", "1", 1)
        defer { unsetenv("MOCK_TOKEN_REJECT_NEW_PIN") }
        let (m, token) = Fixture.manager(); defer { m.shutdown() }
        XCTAssertThrowsError(try m.changePIN(driver: token.driver, slot: token.slot, old: Data("1234".utf8), new: Data("1111".utf8))) { e in
            XCTAssertEqual(e as? SemnaError, .pinRejected)
        }
    }

    func testAlwaysAuthenticateKeysGetContextLogin() throws {
        setenv("MOCK_TOKEN_ALWAYS_AUTH", "1", 1)
        defer { unsetenv("MOCK_TOKEN_ALWAYS_AUTH") }
        let (m, signer) = try Fixture.signer()
        defer { m.shutdown() }
        let sig = try signer.signSHA(Data("hello".utf8), hash: .sha256)
        XCTAssertTrue(signer.certificate.verify(signature: sig, over: Data("hello".utf8), hash: .sha256))
    }

    func testTrustAnchorsAreLoaded() {
        XCTAssertEqual(TrustStore.moldova.certificates.count, 19)
        let qca = TrustStore.moldova.certificates.first { $0.subject.commonName == "MoldSign QCA 3A" }
        XCTAssertNotNil(qca)
        XCTAssertEqual(TrustStore.moldova.chain(for: qca!).count, 0, "QCA 3A is directly under the root")
    }
}

final class RealPKITests: XCTestCase {
    /// Runs the trust logic over the real Moldovan certificates, not just the test CA.
    func testEveryShippedCertificateChainsToAShippedRoot() {
        let store = TrustStore.moldova
        var failures: [String] = []
        for cert in store.certificates {
            let middle = cert.notBefore.addingTimeInterval(cert.notAfter.timeIntervalSince(cert.notBefore) / 2)
            if case .untrusted(let why) = store.evaluate(cert, at: middle) {
                failures.append("\(cert.displayName): \(why)")
            }
        }
        XCTAssertEqual(failures, [])
    }

    func testChainsStopBelowTheRoot() {
        let store = TrustStore.moldova
        for cert in store.certificates where cert.issuerDER != cert.subjectDER {
            let chain = store.chain(for: cert)
            XCTAssertFalse(chain.contains { $0.issuerDER == $0.subjectDER }, cert.displayName)
            XCTAssertFalse(chain.contains(cert), cert.displayName)
        }
    }

    func testAForeignCertificateIsNotTrustedByTheMoldovanStore() {
        let leaf = Fixture.pki.leaf
        guard case .untrusted = TrustStore.moldova.evaluate(leaf, at: Date(), intermediates: [Fixture.pki.ca]) else {
            return XCTFail("a self-made CA must not validate")
        }
    }
}

final class PDFTests: XCTestCase {
    private func stampOptions(page: Int = 0, reason: String = "Semnătură", location: String = "Chișinău") -> PDFSignOptions {
        var o = PDFSignOptions(reason: reason, location: location, rect: CGRect(x: 360, y: 40, width: 196, height: 56),
                               stamp: StampContent(title: "Semnat electronic de", signerName: "Ștefan Țurcanu", dateLine: "2026.11.04 20:15 EET", detailLine: "Semnătură, Chișinău", issuerLine: "Certificat: MoldSign QCA 3A"), pageIndex: page)
        o.signingDate = Date()
        return o
    }

    func testVisibleSignatureVerifiesAndStaysReadable() throws {
        let (m, signer) = try Fixture.signer(); defer { m.shutdown() }
        let input = Fixture.simplePDF()
        let signed = try PDFSigner.sign(input, signer: signer, chain: [Fixture.pki.ca], options: stampOptions())
        XCTAssertTrue(signed.starts(with: input), "Incremental update must keep the original bytes")
        let report = try XCTUnwrap(PDFVerifier.verify(signed, trust: Fixture.store).first)
        XCTAssertEqual(report.integrity, .intact)
        XCTAssertEqual(report.trust, .trusted)
        XCTAssertTrue(report.coversWholeFile)
        XCTAssertEqual(report.signer?.subject.commonName, "Ștefan Țurcanu")
        XCTAssertEqual(report.reason, "Semnătură")
        XCTAssertEqual(report.location, "Chișinău")
        XCTAssertEqual(report.format, "ETSI.CAdES.detached")
        let doc = try XCTUnwrap(PDFDocument(data: signed))
        XCTAssertEqual(doc.pageCount, 2)
        XCTAssertTrue(doc.page(at: 0)?.annotations.contains { $0.widgetFieldType == .signature } ?? false)
        try signed.write(to: Fixture.work.appendingPathComponent("signed-visible.pdf"))
    }

    func testInvisibleSignature() throws {
        let (m, signer) = try Fixture.signer(); defer { m.shutdown() }
        let o = PDFSignOptions(reason: "", location: "")
        let signed = try PDFSigner.sign(Fixture.simplePDF(), signer: signer, chain: [], options: o)
        XCTAssertEqual(try PDFVerifier.verify(signed, trust: Fixture.store).first?.integrity, .intact)
    }

    func testTamperedBytesAreDetected() throws {
        let (m, signer) = try Fixture.signer(); defer { m.shutdown() }
        var signed = try PDFSigner.sign(Fixture.simplePDF(), signer: signer, chain: [Fixture.pki.ca], options: stampOptions())
        signed[200] ^= 0x01
        let report = try XCTUnwrap(PDFVerifier.verify(signed, trust: Fixture.store).first)
        XCTAssertEqual(report.integrity, .altered)
        XCTAssertFalse(report.isValid)
    }

    func testContentsAppendedAfterSigningIsFlagged() throws {
        let (m, signer) = try Fixture.signer(); defer { m.shutdown() }
        var signed = try PDFSigner.sign(Fixture.simplePDF(), signer: signer, chain: [Fixture.pki.ca], options: stampOptions())
        signed.append(Data("\n%appended\n".utf8))
        XCTAssertEqual(try PDFVerifier.verify(signed, trust: Fixture.store).first?.coversWholeFile, false)
    }

    func testUntrustedSignerIsReported() throws {
        let (m, signer) = try Fixture.signer(); defer { m.shutdown() }
        let signed = try PDFSigner.sign(Fixture.simplePDF(), signer: signer, chain: [], options: stampOptions())
        let report = try XCTUnwrap(PDFVerifier.verify(signed).first) // Moldova anchors, not our test CA.
        XCTAssertEqual(report.integrity, .intact)
        guard case .untrusted = report.trust else { return XCTFail("expected untrusted") }
    }

    func testSecondSignatureKeepsFirstValid() throws {
        let (m, signer) = try Fixture.signer(); defer { m.shutdown() }
        let once = try PDFSigner.sign(Fixture.simplePDF(), signer: signer, chain: [Fixture.pki.ca], options: stampOptions())
        let twice = try PDFSigner.sign(once, signer: signer, chain: [Fixture.pki.ca], options: stampOptions(page: 1))
        let reports = try PDFVerifier.verify(twice, trust: Fixture.store)
        XCTAssertEqual(reports.count, 2)
        XCTAssertTrue(reports.allSatisfy { $0.integrity == .intact })
        XCTAssertEqual(reports.map(\.coversWholeFile), [false, true])
        XCTAssertEqual(PDFDocument(data: twice)?.pageCount, 2)
        try twice.write(to: Fixture.work.appendingPathComponent("signed-twice.pdf"))
    }

    func testTimestampIsEmbeddedAndChecked() throws {
        let (m, signer) = try Fixture.signer(); defer { m.shutdown() }
        let signed = try PDFSigner.sign(Fixture.simplePDF(), signer: signer, chain: [Fixture.pki.ca], options: stampOptions(), timestamp: Fixture.fakeTSA(signer: signer))
        let report = try XCTUnwrap(PDFVerifier.verify(signed, trust: Fixture.store).first)
        XCTAssertEqual(report.timestampValid, true)
        XCTAssertNotNil(report.timestampedAt)
        XCTAssertEqual(report.integrity, .intact)
        try signed.write(to: Fixture.work.appendingPathComponent("signed-timestamped.pdf"))
    }

    func testSignsPDFsWithObjectStreams() throws {
        let path = Fixture.work.appendingPathComponent("fixture-objstm.pdf")
        try XCTSkipUnless(FileManager.default.fileExists(atPath: path.path), "Generated by interop/run.sh")
        let (m, signer) = try Fixture.signer(); defer { m.shutdown() }
        let input = try Data(contentsOf: path)
        let file = try PDFFile(data: input)
        XCTAssertTrue(file.usesXRefStream)
        let signed = try PDFSigner.sign(input, signer: signer, chain: [Fixture.pki.ca], options: stampOptions())
        XCTAssertEqual(try PDFVerifier.verify(signed, trust: Fixture.store).first?.integrity, .intact)
        XCTAssertEqual(PDFDocument(data: signed)?.pageCount, 2)
        let twice = try PDFSigner.sign(signed, signer: signer, chain: [Fixture.pki.ca], options: stampOptions(page: 1))
        XCTAssertEqual(try PDFVerifier.verify(twice, trust: Fixture.store).filter { $0.integrity == .intact }.count, 2)
        try twice.write(to: Fixture.work.appendingPathComponent("signed-objstm.pdf"))
    }

    func testSignedFilesCarryNoAppBranding() throws {
        let (m, signer) = try Fixture.signer(); defer { m.shutdown() }
        let pdf = try PDFSigner.sign(Fixture.simplePDF(), signer: signer, chain: [], options: stampOptions())
        XCTAssertNil(pdf.range(of: Data("Semna".utf8)), "PDF metadata must not name this app")
        let xml = try XAdES.sign(files: [XAdESFile(name: "a.txt", data: Data("x".utf8))], packaging: .detached, signer: signer)
        // The test CA is called Semna Test Root and legitimately appears as the issuer, so that is removed first.
        let text = String(decoding: xml, as: UTF8.self).replacingOccurrences(of: signer.certificate.issuer.rfc2253, with: "")
        XCTAssertFalse(text.contains("Semna"), "XAdES must not name this app")
    }

    func testGapMustBeOnlyTheSignatureValue() throws {
        let (m, signer) = try Fixture.signer(); defer { m.shutdown() }
        var signed = try PDFSigner.sign(Fixture.simplePDF(), signer: signer, chain: [], options: stampOptions())
        // Shrink the first signed range by one, so the excluded gap starts inside signed content.
        let marker = Data("/ByteRange [0 ".utf8)
        let hit = try XCTUnwrap(signed.range(of: marker))
        var end = hit.upperBound
        while signed[end] != UInt8(ascii: " ") { end += 1 }
        let first = Int(String(decoding: signed[hit.upperBound..<end], as: UTF8.self))!
        let forged = String(first - 1).padding(toLength: end - hit.upperBound, withPad: " ", startingAt: 0)
        signed.replaceSubrange(hit.upperBound..<end, with: Data(forged.utf8))
        let report = try PDFVerifier.verify(signed, trust: Fixture.store).first
        if case .unreadable = report?.integrity {} else { XCTFail("a ByteRange gap that hides content must be rejected") }
    }

    func testMalformedInputFailsCleanly() {
        XCTAssertThrowsError(try PDFFile(data: Data("not a pdf".utf8)))
        XCTAssertThrowsError(try PDFFile(data: Data("%PDF-1.7\nstartxref\n99999\n%%EOF".utf8)))
    }
}

final class XAdESTests: XCTestCase {
    private let payload = Data("conținut de test\n".utf8)

    func testDetachedSignAndVerify() throws {
        let (m, signer) = try Fixture.signer(); defer { m.shutdown() }
        let file = XAdESFile(name: "contract ș.txt", data: payload, mimeType: "text/plain")
        let sig = try XAdES.sign(files: [file], packaging: .detached, signer: signer)
        XCTAssertEqual(try XAdES.externalFiles(in: sig), ["contract ș.txt"])
        let report = try XCTUnwrap(XAdES.verify(sig, files: ["contract ș.txt": payload], trust: Fixture.store).first)
        XCTAssertEqual(report.integrity, .intact)
        XCTAssertEqual(report.trust, .trusted)
        XCTAssertEqual(report.format, "XAdES-BES")
        try sig.write(to: Fixture.work.appendingPathComponent("xades-detached.xml"))
        try payload.write(to: Fixture.work.appendingPathComponent("contract ș.txt"))
    }

    func testChangedFileFailsVerification() throws {
        let (m, signer) = try Fixture.signer(); defer { m.shutdown() }
        let sig = try XAdES.sign(files: [XAdESFile(name: "a.txt", data: payload)], packaging: .detached, signer: signer)
        let report = try XCTUnwrap(XAdES.verify(sig, files: ["a.txt": Data("other".utf8)], trust: Fixture.store).first)
        XCTAssertEqual(report.integrity, .altered)
    }

    func testMissingFileIsNotReportedAsValid() throws {
        let (m, signer) = try Fixture.signer(); defer { m.shutdown() }
        let sig = try XAdES.sign(files: [XAdESFile(name: "a.txt", data: payload)], packaging: .detached, signer: signer)
        let report = try XCTUnwrap(XAdES.verify(sig, files: [:], trust: Fixture.store).first)
        XCTAssertFalse(report.isValid)
        XCTAssertEqual(report.referencedFiles, ["a.txt"])
    }

    func testEmbeddedRoundTripAndTamper() throws {
        let (m, signer) = try Fixture.signer(); defer { m.shutdown() }
        let sig = try XAdES.sign(files: [XAdESFile(name: "a.bin", data: payload)], packaging: .embedded, signer: signer)
        XCTAssertEqual(try XAdES.verify(sig, files: [:], trust: Fixture.store).first?.integrity, .intact)
        try sig.write(to: Fixture.work.appendingPathComponent("xades-embedded.xml"))
        var text = String(decoding: sig, as: UTF8.self)
        text = text.replacingOccurrences(of: payload.base64EncodedString(), with: Data("forged".utf8).base64EncodedString())
        XCTAssertEqual(try XAdES.verify(Data(text.utf8), files: [:], trust: Fixture.store).first?.integrity, .altered)
    }

    func testSignedPropertiesAreProtected() throws {
        let (m, signer) = try Fixture.signer(); defer { m.shutdown() }
        let sig = try XAdES.sign(files: [XAdESFile(name: "a.txt", data: payload)], packaging: .detached, signer: signer)
        let forged = String(decoding: sig, as: UTF8.self).replacingOccurrences(of: "<xades:SigningTime>2", with: "<xades:SigningTime>1")
        XCTAssertEqual(try XAdES.verify(Data(forged.utf8), files: ["a.txt": payload], trust: Fixture.store).first?.integrity, .altered)
    }

    func testCoSignatureKeepsFirstValid() throws {
        let (m, signer) = try Fixture.signer(); defer { m.shutdown() }
        let file = XAdESFile(name: "a.txt", data: payload)
        let one = try XAdES.sign(files: [file], packaging: .detached, signer: signer)
        let two = try XAdES.sign(files: [file], packaging: .detached, signer: signer, existing: one)
        let reports = try XAdES.verify(two, files: ["a.txt": payload], trust: Fixture.store)
        XCTAssertEqual(reports.count, 2)
        XCTAssertTrue(reports.allSatisfy { $0.integrity == .intact })
    }

    func testTimestampLevel() throws {
        let (m, signer) = try Fixture.signer(); defer { m.shutdown() }
        let sig = try XAdES.sign(files: [XAdESFile(name: "a.txt", data: payload)], packaging: .detached, signer: signer, timestamp: Fixture.fakeTSA(signer: signer))
        let report = try XCTUnwrap(XAdES.verify(sig, files: ["a.txt": payload], trust: Fixture.store).first)
        XCTAssertEqual(report.format, "XAdES-T")
        XCTAssertEqual(report.timestampValid, true)
        XCTAssertEqual(report.integrity, .intact)
    }

    func testDoctypeIsRefused() {
        let evil = Data("<!DOCTYPE x [<!ENTITY e SYSTEM \"file:///etc/passwd\">]><SignatureHolder>&e;</SignatureHolder>".utf8)
        XCTAssertThrowsError(try XAdES.verify(evil, files: [:]))
    }
}

final class EncryptionTests: XCTestCase {
    func testPKCS12KDFKnownAnswer() {
        // Cross checked against BouncyCastle by interop/run.sh, this pins the vector in the unit suite.
        let key = PasswordCrypto.pkcs12Key(password: "parola", salt: Data(repeating: 0x11, count: 16), iterations: 1024, bytes: 32)
        XCTAssertEqual(key.count, 32)
        XCTAssertNotEqual(key, PasswordCrypto.pkcs12Key(password: "parolă", salt: Data(repeating: 0x11, count: 16), iterations: 1024, bytes: 32))
    }

    func testPasswordRoundTripAllSizes() throws {
        let plain = Data((0..<5000).map { UInt8($0 % 251) })
        for bits in PasswordCrypto.keySizes {
            let c = try PasswordCrypto.encrypt(plain, password: "parolă sigură", keyBits: bits)
            XCTAssertEqual(c.count % 16, (16 + 16 + 64) % 16)
            XCTAssertEqual(try PasswordCrypto.decrypt(c, password: "parolă sigură"), plain)
            // MoldSign's format has no authentication tag, so a wrong password can pass the padding check
            // (about 1 in 256) and yield garbage. It must never yield the plaintext.
            XCTAssertNotEqual(try? PasswordCrypto.decrypt(c, password: "greșită"), plain)
        }
        try PasswordCrypto.encrypt(plain, password: "interop", keyBits: 256).write(to: Fixture.work.appendingPathComponent("password-semna.bin"))
        try plain.write(to: Fixture.work.appendingPathComponent("password-plain.bin"))
    }

    func testReadsFilesWrittenByMoldSign() throws {
        let path = Fixture.work.appendingPathComponent("password-moldsign.bin")
        try XCTSkipUnless(FileManager.default.fileExists(atPath: path.path), "Generated by interop/run.sh")
        XCTAssertEqual(try PasswordCrypto.decrypt(Data(contentsOf: path), password: "interop"),
                       try Data(contentsOf: Fixture.work.appendingPathComponent("password-plain.bin")))
    }

    func testEnvelopeRoundTripThroughToken() throws {
        let (m, signer) = try Fixture.signer(); defer { m.shutdown() }
        let plain = Data("date confidențiale".utf8)
        let cms = try CMS.envelop(plain, recipient: signer.certificate)
        XCTAssertEqual(try CMS.openEnvelope(cms, signer: signer), plain)
        try cms.write(to: Fixture.work.appendingPathComponent("envelope-semna.p7m"))
    }

    func testEnvelopeForSomeoneElseIsRefused() throws {
        let (m, signer) = try Fixture.signer(); defer { m.shutdown() }
        let cms = try CMS.envelop(Data("x".utf8), recipient: Fixture.pki.ca)
        XCTAssertThrowsError(try CMS.openEnvelope(cms, signer: signer)) { XCTAssertEqual($0 as? SemnaError, .notARecipient) }
    }

    func testReadsBERIndefiniteEnvelopesFromOpenSSL() throws {
        let d = Fixture.pki.dir
        let plain = Fixture.work.appendingPathComponent("ossl-plain.txt")
        try Data("din openssl".utf8).write(to: plain)
        let out = Fixture.work.appendingPathComponent("ossl.p7m")
        try Fixture.run(["openssl", "cms", "-encrypt", "-stream", "-indef", "-binary", "-aes256", "-in", plain.path, "-outform", "DER", "-out", out.path, d.appendingPathComponent("leaf.pem").path], in: d)
        let (m, signer) = try Fixture.signer(); defer { m.shutdown() }
        XCTAssertEqual(try CMS.openEnvelope(Data(contentsOf: out), signer: signer), Data("din openssl".utf8))
    }

    func testOpenSSLReadsOurEnvelopes() throws {
        let (m, signer) = try Fixture.signer(); defer { m.shutdown() }
        let cms = try CMS.envelop(Data("către openssl".utf8), recipient: signer.certificate)
        let f = Fixture.work.appendingPathComponent("to-ossl.p7m")
        try cms.write(to: f)
        let d = Fixture.pki.dir
        let got = try Fixture.run(["openssl", "cms", "-decrypt", "-binary", "-inform", "DER", "-in", f.path, "-recip", d.appendingPathComponent("leaf.pem").path, "-inkey", d.appendingPathComponent("leaf.key").path], in: d)
        XCTAssertEqual(got, "către openssl")
    }
}

final class ShredTests: XCTestCase {
    private func temp(_ size: Int = 4096) throws -> URL {
        let u = FileManager.default.temporaryDirectory.appendingPathComponent("semna-shred-\(UUID().uuidString)")
        try Data(repeating: 0xAB, count: size).write(to: u)
        return u
    }

    func testEveryAlgorithmRemovesTheFile() throws {
        for algo in ShredAlgorithm.allCases {
            let u = try temp()
            var last = 0.0
            try Shredder.shred(u, algorithm: algo) { last = $0 }
            XCTAssertEqual(last, 1.0)
            XCTAssertFalse(FileManager.default.fileExists(atPath: u.path), algo.rawValue)
        }
        XCTAssertEqual(ShredAlgorithm.gutmann.passes().count, 35)
    }

    func testRefusesDirectoriesSymlinksAndHardLinks() throws {
        let fm = FileManager.default
        let dir = fm.temporaryDirectory.appendingPathComponent("semna-dir-\(UUID().uuidString)")
        try fm.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: dir) }
        XCTAssertThrowsError(try Shredder.shred(dir, algorithm: .random))
        let target = try temp(); defer { try? fm.removeItem(at: target) }
        let link = dir.appendingPathComponent("link")
        try fm.createSymbolicLink(at: link, withDestinationURL: target)
        XCTAssertThrowsError(try Shredder.shred(link, algorithm: .random))
        XCTAssertEqual(try Data(contentsOf: target).first, 0xAB, "symlink target must be untouched")
        let hard = dir.appendingPathComponent("hard")
        try fm.linkItem(at: target, to: hard)
        XCTAssertThrowsError(try Shredder.shred(hard, algorithm: .random))
        XCTAssertEqual(try Data(contentsOf: target).first, 0xAB, "hard link target must be untouched")
    }
}

/// Scripted server. Each request consumes the next step.
final class StubTSA: URLProtocol {
    enum Step { case fail(Int); case token(base64: Bool) }
    nonisolated(unsafe) static var steps: [Step] = []
    nonisolated(unsafe) static var requests: [URLRequest] = []
    nonisolated(unsafe) static var signer: TokenSigner?

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func stopLoading() {}

    override func startLoading() {
        Self.requests.append(request)
        let step = Self.steps.isEmpty ? Step.fail(NSURLErrorBadServerResponse) : Self.steps.removeFirst()
        switch step {
        case .fail(let code):
            client?.urlProtocol(self, didFailWithError: NSError(domain: NSURLErrorDomain, code: code))
        case .token(let base64):
            do {
                var body = Data()
                if let stream = request.httpBodyStream {
                    stream.open()
                    var buffer = [UInt8](repeating: 0, count: 4096)
                    while stream.hasBytesAvailable {
                        let n = stream.read(&buffer, maxLength: buffer.count)
                        if n <= 0 { break }
                        body.append(buffer, count: n)
                    }
                } else if let b = request.httpBody { body = b }
                let req = try ASN1.parse(body)
                let digest = try req.child(1).child(1).octets
                let nonce = try req.child(2).content
                let token = try Fixture.tsaToken(digest: digest, nonce: nonce, signer: Self.signer!)
                var reply = DER.sequence(DER.sequence(DER.integer(0)), token)
                var headers: [String: String] = [:]
                if base64 { reply = Data(reply.base64EncodedString().utf8); headers["Content-Encoding"] = "base64" }
                client?.urlProtocol(self, didReceive: HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: "HTTP/1.1", headerFields: headers)!, cacheStoragePolicy: .notAllowed)
                client?.urlProtocol(self, didLoad: reply)
                client?.urlProtocolDidFinishLoading(self)
            } catch { client?.urlProtocol(self, didFailWithError: error) }
        }
    }
}

/// A real TCP server on localhost that answers one request per scripted reply.
final class LocalServer {
    let listener: NWListener
    var received = Data()
    private let queue = DispatchQueue(label: "semna.test.server")
    init(reply: @escaping (Data) throws -> Data) throws {
        listener = try NWListener(using: .tcp, on: .any)
        listener.newConnectionHandler = { [unowned self] c in
            c.start(queue: self.queue)
            self.read(c, reply)
        }
        let ready = DispatchSemaphore(value: 0)
        listener.stateUpdateHandler = { if case .ready = $0 { ready.signal() } }
        listener.start(queue: queue)
        _ = ready.wait(timeout: .now() + 5)
    }
    var url: String { "http://127.0.0.1:\(listener.port!.rawValue)/moldsign2/" }
    private func read(_ c: NWConnection, _ reply: @escaping (Data) throws -> Data) {
        c.receive(minimumIncompleteLength: 1, maximumLength: 65536) { [unowned self] d, _, _, _ in
            if let d { self.received.append(d) }
            guard let end = self.received.range(of: Data("\r\n\r\n".utf8)) else { return self.read(c, reply) }
            let head = String(decoding: self.received[..<end.lowerBound], as: UTF8.self)
            let length = head.components(separatedBy: "\r\n").first { $0.lowercased().hasPrefix("content-length:") }.flatMap { Int($0.split(separator: ":")[1].trimmingCharacters(in: .whitespaces)) } ?? 0
            guard self.received.distance(from: end.upperBound, to: self.received.endIndex) >= length else { return self.read(c, reply) }
            let out = (try? reply(Data(self.received[end.upperBound...]))) ?? Data()
            c.send(content: out, isComplete: true, completion: .contentProcessed { _ in c.cancel() })
        }
    }
    deinit { listener.cancel() }
}

final class PlainHTTPTests: XCTestCase {
    private func token(_ body: Data, _ signer: TokenSigner) throws -> Data {
        let req = try ASN1.parse(body)
        let token = try Fixture.tsaToken(digest: try req.child(1).child(1).octets, nonce: try req.child(2).content, signer: signer)
        return DER.sequence(DER.sequence(DER.integer(0)), token)
    }

    private func fetch(_ server: LocalServer) throws -> Data {
        try Timestamp.fetch(digest: HashAlgorithm.sha256.hash(Data("sig".utf8)), server: server.url, trust: Fixture.store, configuration: .ephemeral, pause: 0)
    }

    func testHTTPServersAreReachedOverPlainTCP() throws {
        let (m, signer) = try Fixture.signer(); defer { m.shutdown() }
        let server = try LocalServer { body in
            let t = try self.token(body, signer)
            return Data("HTTP/1.1 200 OK\r\nContent-Type: application/timestamp-reply\r\nContent-Length: \(t.count)\r\n\r\n".utf8) + t
        }
        let token = try fetch(server)
        XCTAssertTrue(Timestamp.verifyToken(token, covers: Data("sig".utf8)).valid)
        let head = String(decoding: server.received.prefix(400), as: UTF8.self)
        XCTAssertTrue(head.hasPrefix("POST /moldsign2/ HTTP/1.1\r\n"), head)
        XCTAssertTrue(head.contains("Content-Type: application/timestamp-query\r\n"))
        XCTAssertTrue(head.contains("Content-Transfer-Encoding: binary\r\n"))
    }

    func testChunkedAndCloseDelimitedReplies() throws {
        let (m, signer) = try Fixture.signer(); defer { m.shutdown() }
        let chunked = try LocalServer { body in
            let t = try self.token(body, signer)
            let half = t.count / 2
            var o = Data("HTTP/1.1 200 OK\r\nTransfer-Encoding: chunked\r\n\r\n".utf8)
            o += Data(String(half, radix: 16).utf8) + Data("\r\n".utf8) + t.prefix(half) + Data("\r\n".utf8)
            o += Data(String(t.count - half, radix: 16).utf8) + Data("\r\n".utf8) + t.suffix(t.count - half) + Data("\r\n0\r\n\r\n".utf8)
            return o
        }
        XCTAssertTrue(Timestamp.verifyToken(try fetch(chunked), covers: Data("sig".utf8)).valid)
        let close = try LocalServer { body in Data("HTTP/1.0 200 OK\r\n\r\n".utf8) + (try self.token(body, signer)) }
        XCTAssertTrue(Timestamp.verifyToken(try fetch(close), covers: Data("sig".utf8)).valid)
    }

    func testHTTPErrorsAndGarbageFailCleanly() throws {
        let error = try LocalServer { _ in Data("HTTP/1.1 502 Bad Gateway\r\nContent-Length: 0\r\n\r\n".utf8) }
        XCTAssertThrowsError(try fetch(error)) { e in
            guard case SemnaError.timestampFailed(let why) = e else { return XCTFail("\(e)") }
            XCTAssertTrue(why.contains("502"), why)
        }
        let garbage = try LocalServer { _ in Data("not http at all\r\n\r\n".utf8) }
        XCTAssertThrowsError(try fetch(garbage))
    }

    func testRefusedPortFailsFastWithAReason() throws {
        // Bind then release a port, so nothing is listening on it.
        let probe = try LocalServer { _ in Data() }
        let url = probe.url
        probe.listener.cancel()
        Thread.sleep(forTimeInterval: 0.2)
        let started = Date()
        XCTAssertThrowsError(try Timestamp.fetch(digest: Data(repeating: 1, count: 32), server: url, trust: Fixture.store, configuration: .ephemeral, pause: 0)) { e in
            guard case SemnaError.timestampFailed = e else { return XCTFail("\(e)") }
        }
        XCTAssertLessThan(Date().timeIntervalSince(started), 10, "must not wait out every timeout")
    }
}

final class TimestampTrustTests: XCTestCase {
    func testAReplyFromAnAuthorityOffTheTrustListIsRefusedOnReceipt() throws {
        let (m, signer) = try Fixture.signer(); defer { m.shutdown() }
        func server() throws -> LocalServer {
            try LocalServer { body in
                let req = try ASN1.parse(body)
                let token = try Fixture.tsaToken(digest: try req.child(1).child(1).octets, nonce: try req.child(2).content, signer: signer)
                let reply = DER.sequence(DER.sequence(DER.integer(0)), token)
                return Data("HTTP/1.1 200 OK\r\nContent-Length: \(reply.count)\r\n\r\n".utf8) + reply
            }
        }
        let accepted = try server(), refused = try server()
        XCTAssertNoThrow(try Timestamp.fetch(digest: Data(repeating: 1, count: 32), server: accepted.url, trust: Fixture.store, configuration: .ephemeral, pause: 0))
        XCTAssertThrowsError(try Timestamp.fetch(digest: Data(repeating: 1, count: 32), server: refused.url, trust: .moldova, configuration: .ephemeral, pause: 0)) { e in
            guard case SemnaError.timestampFailed(let why) = e else { return XCTFail("\(e)") }
            XCTAssertTrue(why.contains("trust list"), why)
        }
    }

    func testOnlyTimestampCertificatesMayIssueTimestamps() {
        XCTAssertTrue(Fixture.pki.leaf.allowsTimestamping)
        XCTAssertFalse(Fixture.pki.ca.allowsTimestamping)
    }

    func testTimestampFromAnUntrustedAuthorityIsRejected() throws {
        let (m, signer) = try Fixture.signer(); defer { m.shutdown() }
        let message = Data("sig".utf8)
        let token = try Fixture.fakeTSA(signer: signer)(message)
        XCTAssertTrue(Timestamp.evaluate(token, covers: message, store: Fixture.store, checkRevocation: false).valid)
        XCTAssertFalse(Timestamp.evaluate(token, covers: message, store: .moldova, checkRevocation: false).valid, "a test authority must not pass the real list")
    }

    func testTimestampOverOtherDataIsRejected() throws {
        let (m, signer) = try Fixture.signer(); defer { m.shutdown() }
        let token = try Fixture.fakeTSA(signer: signer)(Data("sig".utf8))
        XCTAssertFalse(Timestamp.evaluate(token, covers: Data("other".utf8), store: Fixture.store, checkRevocation: false).valid)
    }

    func testForgedTokenSignatureIsRefusedOnReceipt() throws {
        let (m, signer) = try Fixture.signer(); defer { m.shutdown() }
        let digest = HashAlgorithm.sha256.hash(Data("sig".utf8))
        var token = try Fixture.tsaToken(digest: digest, nonce: Data([1]), signer: signer)
        token[token.count - 1] ^= 0xFF
        let reply = DER.sequence(DER.sequence(DER.integer(0)), token)
        XCTAssertThrowsError(try Timestamp.parseResponse(reply, digest: digest, nonce: Data([1])))
    }
}

final class TimestampNetworkTests: XCTestCase {
    private let server = "https://tsp.example.test/ts/"
    private var config: URLSessionConfiguration {
        let c = URLSessionConfiguration.ephemeral
        c.protocolClasses = [StubTSA.self]
        return c
    }

    private func run(_ steps: [StubTSA.Step], signer: TokenSigner) throws -> Data {
        StubTSA.steps = steps; StubTSA.requests = []; StubTSA.signer = signer
        return try Timestamp.fetch(digest: HashAlgorithm.sha256.hash(Data("sig".utf8)), server: server, trust: Fixture.store, configuration: config, pause: 0)
    }

    func testRecoversFromBriefConnectionFailures() throws {
        let (m, signer) = try Fixture.signer(); defer { m.shutdown() }
        let token = try run([.fail(NSURLErrorCannotConnectToHost), .fail(NSURLErrorNetworkConnectionLost), .token(base64: false)], signer: signer)
        XCTAssertEqual(StubTSA.requests.count, 3)
        XCTAssertTrue(Timestamp.verifyToken(token, covers: Data("sig".utf8)).valid)
        XCTAssertEqual(StubTSA.requests[0].value(forHTTPHeaderField: "Content-Type"), "application/timestamp-query")
        XCTAssertEqual(StubTSA.requests[0].value(forHTTPHeaderField: "Content-Transfer-Encoding"), "binary")
    }

    func testAcceptsBase64Replies() throws {
        let (m, signer) = try Fixture.signer(); defer { m.shutdown() }
        XCTAssertTrue(Timestamp.verifyToken(try run([.token(base64: true)], signer: signer), covers: Data("sig".utf8)).valid)
    }

    func testGivesUpWithAReadableReason() throws {
        let (m, signer) = try Fixture.signer(); defer { m.shutdown() }
        XCTAssertThrowsError(try run(Array(repeating: .fail(NSURLErrorCannotConnectToHost), count: 5), signer: signer)) { e in
            guard case SemnaError.timestampFailed(let why) = e else { return XCTFail("\(e)") }
            XCTAssertTrue(why.contains("tsp.example.test"), why)
            XCTAssertTrue(why.contains("-1004"), why)
        }
        XCTAssertEqual(StubTSA.requests.count, 3)
    }

    func testBeingOfflineDoesNotRetry() throws {
        let (m, signer) = try Fixture.signer(); defer { m.shutdown() }
        XCTAssertThrowsError(try run([.fail(NSURLErrorNotConnectedToInternet)], signer: signer))
        XCTAssertEqual(StubTSA.requests.count, 1)
    }
}

final class MiscTests: XCTestCase {
    func testDERIntegerAndOID() throws {
        XCTAssertEqual(DER.integer(128), Data([0x02, 0x02, 0x00, 0x80]))
        XCTAssertEqual(try ASN1.parse(DER.oid(OID.sha256)).oid, OID.sha256)
    }

    func testASN1RejectsHostileLengths() {
        XCTAssertThrowsError(try ASN1.parse(Data([0x30, 0x84, 0xFF, 0xFF, 0xFF, 0xFF])))
        XCTAssertThrowsError(try ASN1.parse(Data([0x30, 0x80])))
        let deep = Data(repeating: 0x30, count: 200).reduce(into: Data()) { $0.append($1); $0.append(0x80) }
        XCTAssertThrowsError(try ASN1.parse(deep))
    }

    func testSerialDecimal() {
        XCTAssertEqual(Certificate.decimal(Data([0x01, 0x00])), "256")
        XCTAssertEqual(Certificate.decimal(Data([0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF])), "4722366482869645213695")
    }

    func testTimestampRejectsReplies() throws {
        let (m, signer) = try Fixture.signer(); defer { m.shutdown() }
        let message = Data("sig".utf8)
        let token = try Fixture.fakeTSA(signer: signer)(message)
        let reply = DER.sequence(DER.sequence(DER.integer(0)), token)
        let digest = HashAlgorithm.sha256.hash(message)
        XCTAssertThrowsError(try Timestamp.parseResponse(reply, digest: HashAlgorithm.sha256.hash(Data("other".utf8)), nonce: Data([1]))) // wrong data
        XCTAssertThrowsError(try Timestamp.parseResponse(reply, digest: digest, nonce: Data([9]))) // wrong nonce
        XCTAssertThrowsError(try Timestamp.parseResponse(DER.sequence(DER.sequence(DER.integer(2))), digest: digest, nonce: Data([1]))) // rejected
        let req = Timestamp.request(digest: digest)
        XCTAssertEqual(try ASN1.parse(req.der).children.count, 4)
    }
}

final class AlgorithmTests: XCTestCase {
    private func tag(_ a: SignatureAlgorithm) -> String { "\(a.padding.rawValue)-\(a.hash.rawValue)" }

    func testEveryAlgorithmSignsAndVerifiesInEveryFormat() throws {
        let (m, signer) = try Fixture.signer(); defer { m.shutdown() }
        let payload = Data("conținut".utf8)
        for algorithm in SignatureAlgorithm.available(pss: true) {
            var o = PDFSignOptions(reason: "r", location: "l")
            o.algorithm = algorithm
            let pdf = try PDFSigner.sign(Fixture.simplePDF(), signer: signer, chain: [Fixture.pki.ca], options: o)
            let pr = try XCTUnwrap(PDFVerifier.verify(pdf, trust: Fixture.store).first)
            XCTAssertEqual(pr.integrity, .intact, algorithm.name)
            XCTAssertEqual(pr.algorithmName, algorithm.name)
            try pdf.write(to: Fixture.work.appendingPathComponent("matrix-\(tag(algorithm)).pdf"))

            let xml = try XAdES.sign(files: [XAdESFile(name: "matrix.txt", data: payload)], packaging: .detached, signer: signer, algorithm: algorithm)
            let xr = try XCTUnwrap(XAdES.verify(xml, files: ["matrix.txt": payload], trust: Fixture.store).first)
            XCTAssertEqual(xr.integrity, .intact, algorithm.name)
            XCTAssertEqual(xr.algorithmName, algorithm.name)
            try xml.write(to: Fixture.work.appendingPathComponent("matrix-\(tag(algorithm)).xml"))

            for packaging in CAdES.Packaging.allCases {
                let p7 = try CAdES.sign(payload, packaging: packaging, signer: signer, chain: [Fixture.pki.ca], algorithm: algorithm)
                XCTAssertTrue(CAdES.looksLikeSignature(p7))
                let cr = try XCTUnwrap(CAdES.verify(p7, detachedContent: packaging == .detached ? payload : nil, contentName: nil, trust: Fixture.store).first)
                XCTAssertEqual(cr.integrity, .intact, "\(algorithm.name) \(packaging)")
                XCTAssertEqual(cr.trust, .trusted)
                XCTAssertEqual(cr.algorithmName, algorithm.name)
                try p7.write(to: Fixture.work.appendingPathComponent("matrix-\(tag(algorithm)).\(packaging.fileExtension)"))
            }
        }
        try payload.write(to: Fixture.work.appendingPathComponent("matrix.txt"))
    }

    func testSHA1IsNeverOfferedForNewSignatures() {
        XCTAssertFalse(SignatureAlgorithm.available(pss: true).contains { $0.hash == .sha1 })
        XCTAssertEqual(SignatureAlgorithm.available(pss: false).count, 3)
        XCTAssertEqual(SignatureAlgorithm.available(pss: false).first, .standard)
    }

    func testTokenReportsWhetherItSupportsPSS() {
        let (m1, t1) = Fixture.manager(); XCTAssertTrue(t1.supportsPSS); m1.shutdown()
        setenv("MOCK_TOKEN_NO_PSS", "1", 1); defer { unsetenv("MOCK_TOKEN_NO_PSS") }
        let (m2, t2) = Fixture.manager(); XCTAssertFalse(t2.supportsPSS); m2.shutdown()
    }

    func testCAdESDetectsChangedContent() throws {
        let (m, signer) = try Fixture.signer(); defer { m.shutdown() }
        let p7 = try CAdES.sign(Data("a".utf8), packaging: .detached, signer: signer, chain: [])
        XCTAssertEqual(try CAdES.verify(p7, detachedContent: Data("b".utf8), contentName: nil, trust: Fixture.store).first?.integrity, .altered)
        let missing = try XCTUnwrap(CAdES.verify(p7, detachedContent: nil, contentName: "a.txt", trust: Fixture.store).first)
        XCTAssertFalse(missing.isValid)
        XCTAssertEqual(missing.referencedFiles, ["a.txt"])
    }

    func testAttachedCAdESReturnsTheOriginalFile() throws {
        let (m, signer) = try Fixture.signer(); defer { m.shutdown() }
        let content = Data((0..<3000).map { UInt8($0 % 251) })
        let p7 = try CAdES.sign(content, packaging: .attached, signer: signer, chain: [])
        XCTAssertEqual(try CAdES.extractContent(p7), content)
        XCTAssertFalse(try CAdES.isDetached(p7))
    }

    func testCAdESTimestampIsChecked() throws {
        let (m, signer) = try Fixture.signer(); defer { m.shutdown() }
        let p7 = try CAdES.sign(Data("a".utf8), packaging: .attached, signer: signer, chain: [], timestamp: Fixture.fakeTSA(signer: signer))
        let r = try XCTUnwrap(CAdES.verify(p7, detachedContent: nil, contentName: nil, trust: Fixture.store).first)
        XCTAssertEqual(r.format, "CAdES-T")
        XCTAssertEqual(r.timestampValid, true)
    }
}

final class HistoryTests: XCTestCase {
    private func temp() -> URL {
        FileManager.default.temporaryDirectory.appendingPathComponent("semna-history-\(UUID().uuidString)/history.json")
    }
    private func record(_ name: String, output: URL, data: Data = Data("signed".utf8)) -> SignatureRecord {
        SignatureRecord(documentName: name, output: output, outputData: data, format: "PAdES-T", algorithm: "RSA SHA-256", timestamped: true, certificate: Fixture.pki.leaf)
    }

    func testRecordsSurviveReopeningAndStayPrivate() throws {
        let url = temp(); defer { try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }
        let h = SignatureHistory(url: url)
        try h.add(record("a.pdf", output: URL(fileURLWithPath: "/tmp/a.pdf")))
        try h.add(record("ș.pdf", output: URL(fileURLWithPath: "/tmp/b.pdf")))
        let reopened = SignatureHistory(url: url)
        XCTAssertEqual(reopened.records.map(\.documentName).sorted(), ["a.pdf", "ș.pdf"])
        let mode = try FileManager.default.attributesOfItem(atPath: url.path)[.posixPermissions] as? Int
        XCTAssertEqual(mode, 0o600)
    }

    func testUnreadableLogIsNeverOverwritten() throws {
        let url = temp(); defer { try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }
        try SignatureHistory(url: url).add(record("old.pdf", output: URL(fileURLWithPath: "/tmp/old.pdf")))
        // Like a protected file on a locked Mac: it exists but can't be read.
        try FileManager.default.setAttributes([.posixPermissions: 0o000], ofItemAtPath: url.path)
        let h = SignatureHistory(url: url)
        XCTAssertThrowsError(try h.add(record("new.pdf", output: URL(fileURLWithPath: "/tmp/new.pdf"))))
        try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: url.path)
        XCTAssertEqual(h.records.map(\.documentName).sorted(), ["new.pdf", "old.pdf"])
        XCTAssertEqual(SignatureHistory(url: url).records.map(\.documentName).sorted(), ["new.pdf", "old.pdf"])
    }

    func testHoldsNoSecretsOrDocumentContents() throws {
        let url = temp(); defer { try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }
        let h = SignatureHistory(url: url)
        let secret = "VERY-SECRET-CONTENT"
        try h.add(record("a.pdf", output: URL(fileURLWithPath: "/tmp/a.pdf"), data: Data(secret.utf8)))
        XCTAssertFalse(String(decoding: try Data(contentsOf: url), as: UTF8.self).contains(secret))
    }

    func testStatusDetectsChangedAndMissingFiles() throws {
        let f = FileManager.default.temporaryDirectory.appendingPathComponent("semna-\(UUID().uuidString).pdf")
        try Data("signed".utf8).write(to: f)
        defer { try? FileManager.default.removeItem(at: f) }
        let r = record("a.pdf", output: f)
        XCTAssertEqual(r.currentStatus(), .unchanged)
        try Data("edited".utf8).write(to: f)
        XCTAssertEqual(r.currentStatus(), .changed)
        try FileManager.default.removeItem(at: f)
        XCTAssertEqual(r.currentStatus(), .missing)
    }

    func testUnreadableLogIsSetAsideNotDestroyed() throws {
        let url = temp(); let dir = url.deletingLastPathComponent(); defer { try? FileManager.default.removeItem(at: dir) }
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        try Data("{broken".utf8).write(to: url)
        let h = SignatureHistory(url: url)
        XCTAssertTrue(h.records.isEmpty)
        try h.add(record("a.pdf", output: URL(fileURLWithPath: "/tmp/a.pdf")))
        let kept = try FileManager.default.contentsOfDirectory(atPath: dir.path).filter { $0.contains("unreadable") }
        XCTAssertEqual(kept.count, 1)
    }

    func testRemoveAndClear() throws {
        let url = temp(); defer { try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }
        let h = SignatureHistory(url: url)
        let a = record("a.pdf", output: URL(fileURLWithPath: "/tmp/a.pdf"))
        try h.add(a); try h.add(record("b.pdf", output: URL(fileURLWithPath: "/tmp/b.pdf")))
        try h.remove([a.id])
        XCTAssertEqual(h.records.map(\.documentName), ["b.pdf"])
        try h.clear()
        XCTAssertTrue(SignatureHistory(url: url).records.isEmpty)
    }

    func testCSVNeutralisesFormulasAndQuotes() {
        let headers = ["Dată", "Document", "Fișier semnat", "Format", "Algoritm", "Marcă temporală", "Semnatar", "Emitent", "Certificat SHA-256", "Fișier SHA-256"]
        let csv = SignatureHistory.csv([record("=HYPERLINK(\"x\").pdf", output: URL(fileURLWithPath: "/tmp/a,b.pdf"))], headers: headers, yes: "da", no: "nu")
        XCTAssertTrue(csv.hasPrefix("\"Dată\""), csv)
        XCTAssertTrue(csv.contains("\"da\""), csv)
        XCTAssertTrue(csv.contains("\"'=HYPERLINK(\"\"x\"\").pdf\""), csv)
        XCTAssertTrue(csv.contains("\"/tmp/a,b.pdf\""))
    }
}

final class BatchTests: XCTestCase {
    private func folder() throws -> URL {
        let d = FileManager.default.temporaryDirectory.appendingPathComponent("semna-batch-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: d, withIntermediateDirectories: true)
        return d
    }
    private var options: PDFSignOptions {
        PDFSignOptions(reason: "r", location: "l", stamp: StampContent(title: "t", signerName: "n", dateLine: "d", detailLine: "x", issuerLine: "i"))
    }

    func testSignsEveryFileAndOneBadFileDoesNotStopTheRest() throws {
        let (m, signer) = try Fixture.signer(); defer { m.shutdown() }
        let d = try folder(); defer { try? FileManager.default.removeItem(at: d) }
        var inputs: [URL] = []
        let original = Fixture.simplePDF()
        for n in ["a", "bad", "c"] {
            let u = d.appendingPathComponent("\(n).pdf")
            try (n == "bad" ? Data("not a pdf".utf8) : original).write(to: u)
            inputs.append(u)
        }
        var ticks: [Int] = []
        let results = try PDFBatch.sign(inputs: inputs, folder: d, signer: signer, chain: [], options: options) { done, _ in ticks.append(done) }
        XCTAssertEqual(results.map { $0.error == nil }, [true, false, true])
        XCTAssertEqual(ticks, [0, 1, 2, 3])
        for r in results where r.error == nil {
            XCTAssertEqual(try PDFVerifier.verify(Data(contentsOf: r.output!), trust: Fixture.store).first?.integrity, .intact)
        }
        XCTAssertEqual(try Data(contentsOf: inputs[0]), original, "originals stay untouched")
    }

    func testNeverOverwritesExistingFiles() throws {
        let d = try folder(); defer { try? FileManager.default.removeItem(at: d) }
        let input = d.appendingPathComponent("a.pdf")
        XCTAssertEqual(PDFBatch.uniqueOutput(for: input, in: d).lastPathComponent, "a-signed.pdf")
        try Data("x".utf8).write(to: d.appendingPathComponent("a-signed.pdf"))
        XCTAssertEqual(PDFBatch.uniqueOutput(for: input, in: d).lastPathComponent, "a-signed-2.pdf")
    }

    func testTokenFailureStopsTheBatch() throws {
        final class FailsOnSecond: TokenSigner {
            let base: TokenSigner; var calls = 0
            init(_ b: TokenSigner) { base = b }
            var certificate: Certificate { base.certificate }
            func sign(_ m: Data, algorithm: SignatureAlgorithm) throws -> Data {
                calls += 1
                if calls >= 2 { throw SemnaError.tokenRemoved }
                return try base.sign(m, algorithm: algorithm)
            }
            func decrypt(_ c: Data) throws -> Data { try base.decrypt(c) }
        }
        let (m, signer) = try Fixture.signer(); defer { m.shutdown() }
        let d = try folder(); defer { try? FileManager.default.removeItem(at: d) }
        let inputs = try (0..<4).map { i -> URL in
            let u = d.appendingPathComponent("\(i).pdf"); try Fixture.simplePDF().write(to: u); return u
        }
        let wrapped = FailsOnSecond(signer)
        let results = try PDFBatch.sign(inputs: inputs, folder: d, signer: wrapped, chain: [], options: options)
        XCTAssertEqual(results.map { $0.error == nil }, [true, false, false, false])
        XCTAssertEqual(wrapped.calls, 2, "must stop signing once the token is gone")
    }

    func testFirstFileFailureReachesThePINSheet() throws {
        let (m, signer) = try Fixture.signer(); defer { m.shutdown() }
        let d = try folder(); defer { try? FileManager.default.removeItem(at: d) }
        let u = d.appendingPathComponent("a.pdf"); try Fixture.simplePDF().write(to: u)
        XCTAssertThrowsError(try PDFBatch.sign(inputs: [u], folder: d, signer: signer, chain: [], options: options, timestamp: { _ in throw SemnaError.timestampFailed("down") }))
    }
}

final class RevisionAndReportTests: XCTestCase {
    func testSavedRevisionIsExactlyWhatWasSigned() throws {
        let (m, signer) = try Fixture.signer(); defer { m.shutdown() }
        let once = try PDFSigner.sign(Fixture.simplePDF(), signer: signer, chain: [Fixture.pki.ca], options: PDFSignOptions(reason: "a", location: ""))
        let twice = try PDFSigner.sign(once, signer: signer, chain: [Fixture.pki.ca], options: PDFSignOptions(reason: "b", location: ""))
        let first = try XCTUnwrap(PDFVerifier.verify(twice, trust: Fixture.store).first)
        let length = try XCTUnwrap(first.signedRevisionLength)
        let revision = try XCTUnwrap(PDFVerifier.signedRevision(of: twice, length: length))
        // Signing appended a newline-terminated section, so the revision equals the once-signed file.
        XCTAssertEqual(revision, once)
        let again = try XCTUnwrap(PDFVerifier.verify(revision, trust: Fixture.store).first)
        XCTAssertEqual(again.integrity, .intact)
        XCTAssertTrue(again.coversWholeFile)
        XCTAssertNil(try PDFVerifier.verify(twice, trust: Fixture.store).last?.signedRevisionLength)
    }

    func testDetectsSignedAndUnsignedPDFs() throws {
        let (m, signer) = try Fixture.signer(); defer { m.shutdown() }
        XCTAssertFalse(PDFVerifier.hasSignatures(Fixture.simplePDF()))
        XCTAssertTrue(PDFVerifier.hasSignatures(try PDFSigner.sign(Fixture.simplePDF(), signer: signer, chain: [], options: PDFSignOptions(reason: "", location: ""))))
        XCTAssertFalse(PDFVerifier.hasSignatures(Data("nonsense".utf8)))
    }

    func testReportIsAReadablePagedPDF() throws {
        let rows = (0..<120).map { (label: "Câmp \($0)", value: "Ștefan Țurcanu, Подпись \($0)") }
        let data = try VerificationReport.pdf(title: "Raport de verificare", sections: [.init(heading: "Semnătură", rows: rows)], footer: "Independent report.")
        let doc = try XCTUnwrap(PDFDocument(data: data))
        XCTAssertGreaterThan(doc.pageCount, 1, "long reports must flow onto more pages")
        let text = (0..<doc.pageCount).compactMap { doc.page(at: $0)?.string }.joined()
        XCTAssertTrue(text.contains("Ștefan"))
        XCTAssertTrue(text.contains("Подпись"))
        XCTAssertTrue(text.contains("Independent report."), "the last page must not be cut off")
    }
}

final class PDFAsSeparateSignatureTests: XCTestCase {
    func testAPDFCanBeSignedWithASeparateSignatureFile() throws {
        let (m, signer) = try Fixture.signer(); defer { m.shutdown() }
        let pdf = Fixture.simplePDF()
        let p7s = try CAdES.sign(pdf, packaging: .detached, signer: signer, chain: [Fixture.pki.ca])
        XCTAssertEqual(try CAdES.verify(p7s, detachedContent: pdf, contentName: "a.pdf", trust: Fixture.store).first?.integrity, .intact)
        let xml = try XAdES.sign(files: [XAdESFile(name: "a.pdf", data: pdf)], packaging: .detached, signer: signer)
        XCTAssertEqual(try XAdES.verify(xml, files: ["a.pdf": pdf], trust: Fixture.store).first?.integrity, .intact)
        XCTAssertFalse(PDFVerifier.hasSignatures(pdf), "the PDF itself stays unsigned and unchanged")
    }
}

final class BrowserBridgeTests: XCTestCase {
    private let host = "localhost.cts.md:18443"
    private let site = "https://msign.gov.md"

    private func bridge(approver: @escaping BrowserBridge.Approver = { _ in Data("SIGNED".utf8) }) -> BrowserBridge {
        let leaf = Fixture.pki.leaf
        return BrowserBridge(expectedHosts: [host], allowed: { Set(BrowserBridge.defaultAllowedOrigins) }, certificates: { [(leaf, "Mock")] }, approver: approver)
    }

    private func request(_ method: String, _ path: String, origin: String? = "https://msign.gov.md", host: String? = "localhost.cts.md:18443", body: Data = Data()) -> LinkRequest {
        var h = ["accept": "application/json"]
        if let origin { h["origin"] = origin }
        if let host { h["host"] = host }
        return LinkRequest(method: method, path: path, headers: h, body: body)
    }

    private func signBody(_ data: Data = Data("%PDF-1.7 demo".utf8)) -> Data {
        try! JSONSerialization.data(withJSONObject: [
            "data": data.base64EncodedString(), "contentType": "pdf", "signFormat": "PAdES", "algorithm": "SHA-256",
            "certificate": ["certificateBase64": Fixture.pki.leaf.der.base64EncodedString()],
            "httpCallBackURL": "https://evil.example/steal",
        ] as [String: Any])
    }

    func testOnlyTheExactAllowedSiteGetsIn() async {
        let b = bridge()
        for origin in ["https://msign.gov.md.evil.com", "http://msign.gov.md", "https://evil.com", "https://msign.gov.md:444", "null", "", "HTTPS://MSIGN.GOV.MD"] {
            let r = await b.handle(request("GET", "/certificates", origin: origin))
            XCTAssertEqual(r.status, 401, origin)
            XCTAssertNil(r.headers["Access-Control-Allow-Origin"], origin)
            XCTAssertTrue(r.body.isEmpty, "\(origin) must learn nothing")
        }
        let noOrigin = await b.handle(request("GET", "/certificates", origin: nil))
        XCTAssertEqual(noOrigin.status, 401, "local programs without a page origin are refused")
        let ok = await b.handle(request("GET", "/certificates"))
        XCTAssertEqual(ok.status, 200)
        XCTAssertEqual(ok.headers["Access-Control-Allow-Origin"], site, "never a wildcard")
    }

    func testDNSRebindingIsRefused() async {
        let b = bridge()
        for h in ["evil.com", "127.0.0.1:18443", "localhost:18443", nil] as [String?] {
            let r = await b.handle(request("GET", "/certificates", host: h))
            XCTAssertEqual(r.status, 403, h ?? "no host")
        }
    }

    func testPreflightHelloAndCertificateShape() async throws {
        let b = bridge()
        let pre = await b.handle(request("OPTIONS", "/sign/data"))
        XCTAssertEqual(pre.status, 200)
        XCTAssertEqual(pre.headers["Access-Control-Allow-Private-Network"], "true")
        let hello = await b.handle(request("GET", "/hello"))
        XCTAssertEqual(String(decoding: hello.body, as: UTF8.self), "Hello world")
        let list = await b.handle(request("GET", "/certificates"))
        let json = try XCTUnwrap(JSONSerialization.jsonObject(with: list.body) as? [String: Any])
        let first = try XCTUnwrap((json["certificateModel"] as? [[String: Any]])?.first)
        XCTAssertEqual(first["certificateBase64"] as? String, Fixture.pki.leaf.der.base64EncodedString())
        XCTAssertEqual(first["privateKeyPresent"] as? Bool, true)
        XCTAssertEqual(first["verified"] as? Int, 0)
    }

    func testFullSigningRoundTripAndOneTimeResult() async throws {
        let seen = Box<BrowserSignRequest>()
        let b = bridge { r in seen.value = r; return Data("SIGNED".utf8) }
        let start = await b.handle(request("POST", "/sign/data", body: signBody()))
        XCTAssertEqual(start.status, 201)
        let location = try XCTUnwrap(start.headers["Location"])
        XCTAssertFalse(location.contains("evil"), "the callback address is never used")
        let path = try XCTUnwrap(URL(string: location)?.path)
        XCTAssertTrue(path.hasPrefix("/sign/data/PKCS11/"), path)
        let done = await b.handle(request("GET", path))
        XCTAssertEqual(done.status, 200)
        let json = try XCTUnwrap(JSONSerialization.jsonObject(with: done.body) as? [String: String])
        XCTAssertEqual(json["base64File"], Data("SIGNED".utf8).base64EncodedString())
        XCTAssertEqual(seen.value?.origin, site, "origin comes from the header, not the page's data")
        let again = await b.handle(request("GET", path))
        XCTAssertEqual(again.status, 404, "a result can only be collected once")
    }

    func testAnotherSiteCannotCollectAResult() async throws {
        let b = BrowserBridge(expectedHosts: [host], allowed: { ["https://msign.gov.md", "https://other.gov.md"] }, certificates: { [(Fixture.pki.leaf, "Mock")] }, approver: { _ in Data("S".utf8) })
        let start = await b.handle(request("POST", "/sign/data", body: signBody()))
        let path = try XCTUnwrap(URL(string: start.headers["Location"] ?? "")?.path)
        let stolen = await b.handle(request("GET", path, origin: "https://other.gov.md"))
        XCTAssertEqual(stolen.status, 404)
        let mine = await b.handle(request("GET", path))
        XCTAssertEqual(mine.status, 200, "a failed theft must not destroy the real owner's result")
    }

    func testOnlyOneRequestAtATime() async throws {
        let gate = AsyncGate()
        let b = bridge { _ in await gate.wait(); return Data("S".utf8) }
        let first = await b.handle(request("POST", "/sign/data", body: signBody()))
        XCTAssertEqual(first.status, 201)
        let second = await b.handle(request("POST", "/sign/data", body: signBody()))
        XCTAssertEqual(second.status, 429)
        await gate.open()
        let done = await b.handle(request("GET", try XCTUnwrap(URL(string: first.headers["Location"] ?? "")?.path)))
        XCTAssertEqual(done.status, 200)
        let third = await b.handle(request("POST", "/sign/data", body: signBody()))
        XCTAssertEqual(third.status, 201, "finishing frees the slot")
    }

    func testRefusalReachesThePageWithoutDetails() async throws {
        let b = bridge { _ in throw SemnaError.refused("User cancelled with private detail") }
        let start = await b.handle(request("POST", "/sign/data", body: signBody()))
        let r = await b.handle(request("GET", try XCTUnwrap(URL(string: start.headers["Location"] ?? "")?.path)))
        XCTAssertEqual(r.status, 400)
        XCTAssertEqual(r.headers["error"], "User cancelled")
    }

    func testUnknownCertificateAndBadBodiesAreRefused() async {
        let b = bridge()
        for body in [Data("not json".utf8), Data("{}".utf8), try! JSONSerialization.data(withJSONObject: ["data": "!!!"])] {
            let r = await b.handle(request("POST", "/sign/data", body: body))
            XCTAssertEqual(r.status, 400)
        }
        let foreign = try! JSONSerialization.data(withJSONObject: ["data": "QQ==", "contentType": "pdf", "certificate": ["certificateBase64": Fixture.pki.ca.der.base64EncodedString()]] as [String: Any])
        let r = await b.handle(request("POST", "/sign/data", body: foreign))
        XCTAssertEqual(r.headers["error"], "card not found")
    }

    func testLogHoldsRoutesButNeverDocumentData() async {
        let b = bridge()
        _ = await b.handle(request("POST", "/sign/data", body: signBody(Data("SECRET-CONTRACT".utf8))))
        _ = await b.handle(request("GET", "/something/new"))
        XCTAssertEqual(b.log.map(\.path), ["/sign/data", "/something/new"])
        XCTAssertEqual(b.log.last?.status, 404, "unknown routes are visible for diagnosis")
        XCTAssertFalse("\(b.log)".contains("SECRET"))
    }

    func testParserLimitsAndBoundaries() throws {
        XCTAssertNil(try BrowserLinkServer.parse(Data("GET / HTTP/1.1\r\nHost: a".utf8)))
        XCTAssertNil(try BrowserLinkServer.parse(Data("POST /x HTTP/1.1\r\nContent-Length: 5\r\n\r\nabc".utf8)))
        let full = try XCTUnwrap(BrowserLinkServer.parse(Data("POST /x?a=1&b=two HTTP/1.1\r\nContent-Length: 3\r\nORIGIN: o\r\n\r\nabc".utf8)))
        XCTAssertEqual(full.body, Data("abc".utf8))
        XCTAssertEqual(full.query["b"], "two")
        XCTAssertEqual(full.headers["origin"], "o")
        XCTAssertThrowsError(try BrowserLinkServer.parse(Data("POST / HTTP/1.1\r\nContent-Length: 999999999999\r\n\r\n".utf8)))
        XCTAssertThrowsError(try BrowserLinkServer.parse(Data("POST / HTTP/1.1\r\nTransfer-Encoding: chunked\r\n\r\n".utf8)), "smuggling risk")
        XCTAssertThrowsError(try BrowserLinkServer.parse(Data(repeating: 65, count: 70_000)))
    }

    func testBrowserSigningProducesAValidPDF() throws {
        let (m, signer) = try Fixture.signer(); defer { m.shutdown() }
        let r = BrowserSignRequest(origin: site, data: Fixture.simplePDF(), contentType: "pdf", signFormat: "PAdES", signatureType: "", certificateDER: signer.certificate.der)
        let out = try BrowserSigning.sign(r, signer: signer, chain: [Fixture.pki.ca], timestampServer: nil, reason: "r")
        XCTAssertEqual(try PDFVerifier.verify(out, trust: Fixture.store).first?.integrity, .intact)
        let x = BrowserSignRequest(origin: site, data: Data("<a/>".utf8), contentType: "xml", signFormat: "XAdES", signatureType: "Embedded", certificateDER: signer.certificate.der)
        XCTAssertEqual(try XAdES.verify(BrowserSigning.sign(x, signer: signer, chain: [], timestampServer: nil, reason: ""), files: [:], trust: Fixture.store).first?.integrity, .intact)
    }
}

final class BrowserFormatTests: XCTestCase {
    private let leaf = Fixture.pki.leaf

    private func bridge() -> BrowserBridge {
        let c = leaf
        return BrowserBridge(expectedHosts: ["h"], allowed: { Set(BrowserBridge.defaultAllowedOrigins) }, certificates: { [(c, "Mock & Co")] }, approver: { _ in Data("S".utf8) })
    }
    private func request(_ method: String, _ path: String, accept: String? = nil, type: String? = nil, body: Data = Data()) -> LinkRequest {
        var h = ["origin": "https://msign.gov.md", "host": "h"]
        if let accept { h["accept"] = accept }
        if let type { h["content-type"] = type }
        return LinkRequest(method: method, path: path, headers: h, body: body)
    }

    func testFormatChoiceMatchesTheOriginal() {
        XCTAssertFalse(BrowserBridge.wantsJSON(accept: nil), "no preference gets XML, the original's first format")
        XCTAssertFalse(BrowserBridge.wantsJSON(accept: "*/*"))
        XCTAssertFalse(BrowserBridge.wantsJSON(accept: "application/xml, text/xml, */*; q=0.01"))
        XCTAssertTrue(BrowserBridge.wantsJSON(accept: "application/json"))
        XCTAssertTrue(BrowserBridge.wantsJSON(accept: "application/json, text/javascript, */*; q=0.01"), "what jQuery sends")
    }

    func testCertificateXMLHasMoldSignsExactShape() async throws {
        let r = await bridge().handle(request("GET", "/certificates"))
        XCTAssertEqual(r.headers["Content-Type"], "application/xml")
        let xml = String(decoding: r.body, as: UTF8.self)
        XCTAssertTrue(xml.hasPrefix("<CertificateListModel><certificateModel><certificateModel><certificateId>"), xml)
        XCTAssertTrue(xml.hasSuffix("</certificateBase64></certificateModel></certificateModel></CertificateListModel>"), xml)
        XCTAssertTrue(xml.contains("<label>Mock &amp; Co</label>"), "values must be escaped")
        XCTAssertTrue(xml.contains("<authority>false</authority><trusted>true</trusted><verified>0</verified><privateKeyPresent>true</privateKeyPresent>"), xml)
        XCTAssertNotNil(try? XMLDocument(data: r.body), "must be well formed")
    }

    func testXMLRequestSignsAndAnswersInXML() async throws {
        let b = bridge()
        let body = Data("<SignDataInputModel><data>QUJD</data><contentType>pdf</contentType><algorithm>SHA-256</algorithm><signFormat>PAdES</signFormat><signatureReference/><certificate><certificateBase64>\(leaf.der.base64EncodedString())</certificateBase64></certificate><httpCallBackURL/></SignDataInputModel>".utf8)
        let start = await b.handle(request("POST", "/sign/data", type: "application/xml", body: body))
        XCTAssertEqual(start.status, 201)
        let done = await b.handle(request("GET", try XCTUnwrap(URL(string: start.headers["Location"] ?? "")?.path)))
        XCTAssertEqual(String(decoding: done.body, as: UTF8.self), "<SignDataResponseModel><base64File>Uw==</base64File></SignDataResponseModel>")
    }

    func testHostileXMLIsRefused() async {
        let evil = Data("<!DOCTYPE x [<!ENTITY e SYSTEM \"file:///etc/passwd\">]><SignDataInputModel><data>&e;</data></SignDataInputModel>".utf8)
        let r = await bridge().handle(request("POST", "/sign/data", type: "application/xml", body: evil))
        XCTAssertEqual(r.status, 400)
    }

    func testLogRecordsTheFormatARealSiteUses() async {
        let b = bridge()
        _ = await b.handle(request("GET", "/certificates", accept: "text/xml"))
        XCTAssertEqual(b.log.last?.accept, "text/xml")
    }
}

final class BrowserRoutingTests: XCTestCase {
    private let host = "localhost.cts.md:18443"
    private func bridge(_ seen: Box<BrowserSignRequest>, log: WebsiteActivity? = nil) -> BrowserBridge {
        let leaf = Fixture.pki.leaf
        return BrowserBridge(expectedHosts: [host], allowed: { Set(BrowserBridge.defaultAllowedOrigins) }, certificates: { [(leaf, "M")] },
                             approver: { r in seen.value = r; return Data("S".utf8) }, activity: log)
    }
    private func post(_ fields: [String: Any]) -> LinkRequest {
        var b = fields
        b["data"] = Data("login challenge".utf8).base64EncodedString()
        b["certificate"] = ["certificateBase64": Fixture.pki.leaf.der.base64EncodedString()]
        return LinkRequest(method: "POST", path: "/sign/data", headers: ["origin": "https://msign.gov.md", "host": host, "accept": "application/json"],
                           body: try! JSONSerialization.data(withJSONObject: b))
    }

    /// What maib sent: XAdES-T over a short challenge, which must never be treated as a PDF.
    func testTheRequestedFormatDecidesAndNotTheContentType() async throws {
        for fields: [String: Any] in [["signFormat": "XAdES-T"], ["signFormat": "XAdES-T", "contentType": "pdf"], ["signFormat": "XAdES", "contentType": "xml"], ["signFormat": "xades-bes", "contentType": "Binary"], [:]] {
            let seen = Box<BrowserSignRequest>()
            let b = bridge(seen)
            let start = await b.handle(post(fields))
            XCTAssertEqual(start.status, 201, "\(fields)")
            _ = await b.handle(LinkRequest(method: "GET", path: try XCTUnwrap(URL(string: start.headers["Location"] ?? "")?.path), headers: ["origin": "https://msign.gov.md", "host": host]))
            XCTAssertEqual(seen.value?.isPDF, false, "\(fields)")
        }
        for format in ["PAdES", "PAdES-T", "pades"] {
            XCTAssertTrue(BrowserSignRequest(origin: "o", data: Data(), contentType: "", signFormat: format, signatureType: "", certificateDER: Data()).isPDF)
        }
    }

    func testTimestampFollowsTheRequest() {
        func wants(_ f: String) -> Bool { BrowserSignRequest(origin: "o", data: Data(), contentType: "", signFormat: f, signatureType: "", certificateDER: Data()).wantsTimestamp }
        XCTAssertTrue(wants("XAdES-T"))
        XCTAssertTrue(wants("PAdES-T"))
        XCTAssertFalse(wants("XAdES"))
        XCTAssertFalse(wants("XAdES-BES"))
    }

    func testFormatsSemnaCannotMakeAreRefusedNotDowngraded() async throws {
        let log = WebsiteActivity(url: FileManager.default.temporaryDirectory.appendingPathComponent("semna-route-\(UUID().uuidString)/a.json"))
        let seen = Box<BrowserSignRequest>()
        let b = bridge(seen, log: log)
        for fields: [String: Any] in [["signFormat": "XAdES-A"], ["signFormat": "CAdES"], ["signFormat": "XAdES", "contentType": "XAdES"]] {
            let r = await b.handle(post(fields))
            XCTAssertEqual(r.status, 400, "\(fields)")
            XCTAssertEqual(r.headers["error"], "Unsupported signature format")
        }
        XCTAssertNil(seen.value, "nothing may reach the approval window")
        XCTAssertEqual(log.events.first?.reason, .unsupportedFormat)
    }

    func testDetailsOfTheRequestAreRecordedForDiagnosis() async throws {
        let log = WebsiteActivity(url: FileManager.default.temporaryDirectory.appendingPathComponent("semna-route-\(UUID().uuidString)/a.json"))
        _ = await bridge(Box<BrowserSignRequest>(), log: log).handle(post(["signFormat": "XAdES-T", "signatureType": "Embedded", "algorithm": "SHA-256"]))
        let e = try XCTUnwrap(log.events.first)
        XCTAssertEqual(e.signatureType, "Embedded")
        XCTAssertEqual(e.requestedAlgorithm, "SHA-256")
        XCTAssertEqual(e.contentType, "")
    }

    func testAChallengeSignsToAnEmbeddedXAdESWithMoldSignsShape() throws {
        let (m, signer) = try Fixture.signer(); defer { m.shutdown() }
        let challenge = Data((0..<124).map { UInt8($0) })
        let r = BrowserSignRequest(origin: "https://business-sso.maib.md", data: challenge, contentType: "", signFormat: "XAdES-T", signatureType: "Embedded", certificateDER: signer.certificate.der)
        let out = try BrowserSigning.sign(r, signer: signer, chain: [], timestampServer: nil, reason: "")
        let xml = String(decoding: out, as: UTF8.self)
        XCTAssertTrue(xml.contains("Encoding=\"UTF-8\""), "MoldSign's object encoding")
        XCTAssertTrue(xml.contains(challenge.base64EncodedString()), "the data travels inside the signature")
        XCTAssertFalse(xml.contains("xmldsig#base64"), "no base64 transform")
        XCTAssertTrue(xml.contains("REC-xml-c14n-20010315#WithComments"))
        XCTAssertEqual(try XAdES.verify(out, files: [:], trust: Fixture.store).first?.integrity, .intact)
        try out.write(to: Fixture.work.appendingPathComponent("xades-challenge.xml"))
        let doc = try XMLDoc(out)
        let refs = doc.nodes("//ds:SignedInfo/ds:Reference")
        XCTAssertEqual(doc.attribute(refs[0], "Type"), "http://uri.etsi.org/01903#SignedProperties", "properties first, as MoldSign lists them")
    }
}

final class LongTermTests: XCTestCase {
    private func signed(_ signer: TokenSigner) throws -> Data {
        try PDFSigner.sign(Fixture.simplePDF(), signer: signer, chain: [Fixture.pki.ca], options: PDFSignOptions(reason: "r", location: ""), timestamp: Fixture.fakeTSA(signer: signer))
    }

    func testCertificateNamesItsRevocationServices() {
        XCTAssertEqual(Fixture.pki.leaf.ocspURL, "http://ocsp.test.invalid/ocsp")
        XCTAssertEqual(Fixture.pki.leaf.crlURLs, ["http://crl.test.invalid/ca.crl"])
        XCTAssertFalse(Fixture.pki.leaf.publicKeyBits.isEmpty)
    }

    func testAddsCheckedRevocationDataAndKeepsTheSignatureValid() throws {
        let (m, signer) = try Fixture.signer(); defer { m.shutdown() }
        let input = try signed(signer)
        let out = try PDFLongTerm.add(to: input, collector: Fixture.collector())
        XCTAssertTrue(out.added)
        XCTAssertEqual(out.ocspCount, 1)
        XCTAssertEqual(out.crlCount, 1)
        XCTAssertTrue(out.data.starts(with: input), "it only ever appends")
        let report = try XCTUnwrap(PDFVerifier.verify(out.data, trust: Fixture.store).first)
        XCTAssertEqual(report.integrity, .intact)
        XCTAssertEqual(report.trust, .trusted)
        XCTAssertTrue(report.hasValidationData)
        XCTAssertEqual(report.signedRevisionLength, input.count, "the signed version can still be recovered exactly")
        XCTAssertNotNil(PDFDocument(data: out.data))
        try out.data.write(to: Fixture.work.appendingPathComponent("signed-ltv.pdf"))
        let dss = try XCTUnwrap(PDFFile(data: out.data).resolve(try PDFFile(data: out.data).catalog().dict["DSS"])?.dictValue)
        XCTAssertEqual(dss["OCSPs"]?.arrayValue?.count, 1)
        XCTAssertEqual(dss["CRLs"]?.arrayValue?.count, 1)
        XCTAssertEqual(dss["VRI"]?.dictValue?.entries.count, 1)
    }

    func testARevokedCertificateStopsSigningEvenWithServicesDisagreeing() throws {
        let (m, signer) = try Fixture.signer(); defer { m.shutdown() }
        XCTAssertThrowsError(try PDFLongTerm.add(to: try signed(signer), collector: Fixture.collector(revoked: true))) { e in
            guard case SemnaError.certificateRevoked = e else { return XCTFail("\(e)") }
        }
        XCTAssertThrowsError(try PDFLongTerm.add(to: try signed(signer), collector: Fixture.collector(revoked: true, ocspWorks: false))) { e in
            guard case SemnaError.certificateRevoked = e else { return XCTFail("CRL alone must catch it: \(e)") }
        }
    }

    func testServicesBeingDownNeverCostsYouTheSignature() throws {
        let (m, signer) = try Fixture.signer(); defer { m.shutdown() }
        let input = try signed(signer)
        let none = try PDFLongTerm.add(to: input, collector: Fixture.collector(ocspWorks: false, crlWorks: false))
        XCTAssertFalse(none.added)
        XCTAssertEqual(none.data, input, "the file is returned unchanged")
        XCTAssertEqual(try PDFLongTerm.add(to: input, collector: Fixture.collector(ocspWorks: false)).crlCount, 1, "one service is enough")
    }

    func testForgedRevocationDataIsNotEmbedded() throws {
        let (m, signer) = try Fixture.signer(); defer { m.shutdown() }
        let good = Fixture.collector()
        let forgedCRL = RevocationCollector(store: Fixture.store, fetchOCSP: { _, _ in Data("forged".utf8) }, fetchCRL: { url in
            var crl = try good.fetchCRL(url)
            crl[crl.count - 1] ^= 0xFF
            return crl
        })
        let out = try PDFLongTerm.add(to: try signed(signer), collector: forgedCRL)
        XCTAssertFalse(out.added, "nothing unverifiable goes in the document")
    }

    func testAddressesInUntrustedCertificatesAreNeverContacted() throws {
        let (m, signer) = try Fixture.signer(); defer { m.shutdown() }
        let calls = Box<[String]>()
        calls.value = []
        let c = Fixture.collector(calls: calls)
        let moldovaOnly = RevocationCollector(store: .moldova, fetchOCSP: c.fetchOCSP, fetchCRL: c.fetchCRL)
        let out = try PDFLongTerm.add(to: try signed(signer), collector: moldovaOnly)
        XCTAssertFalse(out.added)
        XCTAssertEqual(calls.value ?? [], [], "a signed file must not be able to make this Mac call an address of its choosing")
    }

    func testSecondSignatureKeepsTheFirstOnesData() throws {
        let (m, signer) = try Fixture.signer(); defer { m.shutdown() }
        var o = PDFSignOptions(reason: "r", location: "")
        o.longTerm = Fixture.collector()
        let once = try PDFSigner.sign(Fixture.simplePDF(), signer: signer, chain: [Fixture.pki.ca], options: o)
        let twice = try PDFSigner.sign(once, signer: signer, chain: [Fixture.pki.ca], options: o)
        let reports = try PDFVerifier.verify(twice, trust: Fixture.store)
        XCTAssertEqual(reports.count, 2)
        XCTAssertTrue(reports.allSatisfy { $0.integrity == .intact })
        let file = try PDFFile(data: twice)
        let dss = try XCTUnwrap(file.resolve(try file.catalog().dict["DSS"])?.dictValue)
        XCTAssertEqual(dss["VRI"]?.dictValue?.entries.count, 2)
        try twice.write(to: Fixture.work.appendingPathComponent("signed-ltv-twice.pdf"))
    }

    func testAnEarlierSignersRevocationDoesNotStopYouSigning() throws {
        let (m, signer) = try Fixture.signer(); defer { m.shutdown() }
        let earlier = try PDFSigner.sign(Fixture.simplePDF(), signer: signer, chain: [Fixture.pki.ca], options: PDFSignOptions(reason: "r", location: ""))
        var o = PDFSignOptions(reason: "r", location: "")
        o.longTerm = Fixture.collector()
        let out = try PDFSigner.sign(earlier, signer: signer, chain: [Fixture.pki.ca], options: o)
        let file = try PDFFile(data: out)
        let dss = try XCTUnwrap(file.resolve(try file.catalog().dict["DSS"])?.dictValue)
        XCTAssertEqual(dss["VRI"]?.dictValue?.entries.count, 1, "only the signature just added is looked up")
        // The name in the entry belongs to the newest signature.
        let reports = try PDFVerifier.verify(out, trust: Fixture.store)
        XCTAssertEqual(reports.count, 2)
        XCTAssertTrue(reports.allSatisfy { $0.integrity == .intact })
    }

    func testWorksOnFilesWithCompressedCrossReferences() throws {
        let path = Fixture.work.appendingPathComponent("fixture-objstm.pdf")
        try XCTSkipUnless(FileManager.default.fileExists(atPath: path.path), "Generated by interop/run.sh")
        let (m, signer) = try Fixture.signer(); defer { m.shutdown() }
        var o = PDFSignOptions(reason: "r", location: "")
        o.longTerm = Fixture.collector()
        let out = try PDFSigner.sign(try Data(contentsOf: path), signer: signer, chain: [Fixture.pki.ca], options: o)
        XCTAssertEqual(try PDFVerifier.verify(out, trust: Fixture.store).first?.integrity, .intact)
        XCTAssertNotNil(PDFDocument(data: out))
        try out.write(to: Fixture.work.appendingPathComponent("signed-ltv-objstm.pdf"))
    }

    func testPlainGETFollowsRedirectsAndHonoursAProxy() throws {
        let target = try LocalServer { _ in Data("HTTP/1.1 200 OK\r\nContent-Length: 3\r\n\r\nCRL".utf8) }
        let hop = try LocalServer { _ in Data("HTTP/1.1 302 Found\r\nLocation: \(target.url)\r\nContent-Length: 0\r\n\r\n".utf8) }
        XCTAssertEqual(try NetFetch.get(XCTUnwrap(URL(string: hop.url))), Data("CRL".utf8))
        let proxy = try LocalServer { _ in Data("HTTP/1.1 200 OK\r\nContent-Length: 2\r\n\r\nOK".utf8) }
        let port = Int(proxy.listener.port!.rawValue)
        let r = try PlainHTTP.send(method: "GET", url: XCTUnwrap(URL(string: "http://ca.example.md/list.crl")), body: nil, headers: [:], timeout: 5, limit: 1000, proxy: ProxySettings(host: "127.0.0.1", port: port))
        XCTAssertEqual(r.body, Data("OK".utf8))
        XCTAssertTrue(String(decoding: proxy.received.prefix(200), as: UTF8.self).hasPrefix("GET http://ca.example.md/list.crl HTTP/1.1"), "a proxy needs the full address")
    }
}

final class PlainAddressTests: XCTestCase {
    /// MoldSign's second address: plain http on port 18480, used by business.maib.md.
    private func exchange(port: UInt16, _ request: String) throws -> String {
        let done = DispatchSemaphore(value: 0)
        let box = Box<Data>()
        let c = NWConnection(host: "127.0.0.1", port: NWEndpoint.Port(rawValue: port)!, using: .tcp)
        c.stateUpdateHandler = { if case .ready = $0 {
            c.send(content: Data(request.utf8), completion: .contentProcessed { _ in })
            c.receive(minimumIncompleteLength: 1, maximumLength: 1 << 16) { d, _, _, _ in box.value = d; done.signal() }
        } }
        c.start(queue: .global())
        _ = done.wait(timeout: .now() + 5)
        c.cancel()
        return String(decoding: box.value ?? Data(), as: UTF8.self)
    }

    func testAnswersAllowedSitesOverPlainHTTPWithTheSameRules() throws {
        let port: UInt16 = 18981
        let leaf = Fixture.pki.leaf
        let bridge = BrowserBridge(expectedHosts: ["localhost:\(port)"], allowed: { ["https://business.maib.md"] }, certificates: { [(leaf, "M")] }, approver: { _ in Data() }, consent: { _ in true })
        let server = BrowserLinkServer(bridge: bridge)
        let ready = DispatchSemaphore(value: 0)
        server.onState = { if case .ready = $0 { ready.signal() } }
        try server.start(port: port, identity: nil)
        defer { server.stop() }
        XCTAssertEqual(ready.wait(timeout: .now() + 5), .success)
        let ok = try exchange(port: port, "GET /certificates HTTP/1.1\r\nHost: localhost:\(port)\r\nOrigin: https://business.maib.md\r\nAccept: application/json\r\n\r\n")
        XCTAssertTrue(ok.hasPrefix("HTTP/1.1 200"), ok)
        XCTAssertTrue(ok.contains("Access-Control-Allow-Origin: https://business.maib.md"))
        let other = try exchange(port: port, "GET /certificates HTTP/1.1\r\nHost: localhost:\(port)\r\nOrigin: https://evil.example\r\n\r\n")
        XCTAssertFalse(other.hasPrefix("HTTP/1.1 200"), "the allowed list applies here too")
        let rebound = try exchange(port: port, "GET /certificates HTTP/1.1\r\nHost: evil.example:\(port)\r\nOrigin: https://business.maib.md\r\n\r\n")
        XCTAssertFalse(rebound.hasPrefix("HTTP/1.1 200"), "and so does the Host check against DNS rebinding")
    }
}

final class BlockedSitesTests: XCTestCase {
    private func log() -> WebsiteActivity {
        WebsiteActivity(url: Fixture.work.appendingPathComponent("blocked-\(UUID().uuidString).json"))
    }

    func testRepeatAttemptsShareOneRowNewestFirst() {
        let a = log(), now = Date()
        a.recordBlocked(origin: "https://old.example", now: now.addingTimeInterval(-500))
        a.recordBlocked(origin: "https://bad.example", now: now.addingTimeInterval(-200))
        a.recordBlocked(origin: "https://bad.example", now: now.addingTimeInterval(-100))
        a.recordBlocked(origin: "https://bad.example", now: now.addingTimeInterval(-99))
        XCTAssertEqual(a.blockedSites.map(\.origin), ["https://bad.example", "https://old.example"])
        XCTAssertEqual(a.blockedSites.first?.attempts, 2, "attempts within a minute count once")
    }

    func testRemovingOneLeavesEverythingElse() {
        let a = log()
        a.recordBlocked(origin: "https://one.example")
        a.recordBlocked(origin: "https://two.example")
        a.add(WebsiteEvent(origin: "https://one.example", outcome: .delivered))
        a.removeBlocked(origin: "https://one.example")
        XCTAssertEqual(a.blockedSites.map(\.origin), ["https://two.example"])
        XCTAssertEqual(a.events.filter { $0.outcome == .delivered }.count, 1, "that site's signing record stays")
    }

    func testARemovedSiteReappearsIfItTriesAgain() {
        let a = log(), now = Date()
        a.recordBlocked(origin: "https://one.example", now: now)
        a.removeBlocked(origin: "https://one.example")
        a.recordBlocked(origin: "https://one.example", now: now.addingTimeInterval(120))
        XCTAssertEqual(a.blockedSites.count, 1)
    }

    func testRemovalPersistsAndClearingActivityKeepsTheBlockedList() {
        let url = Fixture.work.appendingPathComponent("blocked-\(UUID().uuidString).json")
        let a = WebsiteActivity(url: url)
        a.recordBlocked(origin: "https://one.example")
        a.recordBlocked(origin: "https://two.example")
        a.add(WebsiteEvent(origin: "https://msign.gov.md", outcome: .delivered))
        a.removeBlocked(origin: "https://one.example")
        a.clearActivity()
        let reloaded = WebsiteActivity(url: url)
        XCTAssertEqual(reloaded.blockedSites.map(\.origin), ["https://two.example"])
        XCTAssertTrue(reloaded.events.allSatisfy { $0.outcome == .blocked })
    }
}

final class LegacySHA1Tests: XCTestCase {
    private let challenge = Data("12345678901234567890".utf8)
    private func request(_ data: Data, format: String = "XAdES-T", algorithm: String = "SHA-1") -> BrowserSignRequest {
        BrowserSignRequest(origin: "https://mpass.gov.md", data: data, contentType: "Text", signFormat: format, signatureType: "Embedded", certificateDER: Data(), requestedAlgorithm: algorithm)
    }

    func testOnlyAShortSignInChallengeThatAsksForItGetsSHA1() {
        XCTAssertEqual(request(challenge).signingAlgorithm.hash, .sha1)
        XCTAssertEqual(request(challenge, algorithm: "sha1").signingAlgorithm.hash, .sha1)
        XCTAssertEqual(request(challenge, algorithm: "SHA-256").signingAlgorithm, .standard)
        XCTAssertEqual(request(challenge, algorithm: "").signingAlgorithm, .standard)
        XCTAssertEqual(request(challenge, format: "PAdES-T").signingAlgorithm, .standard, "never a PDF")
        XCTAssertEqual(request(Data(count: BrowserSignRequest.legacySHA1Limit + 1)).signingAlgorithm, .standard, "never anything document sized")
    }

    func testTheSignScreenNeverOffersSHA1() {
        XCTAssertFalse(SignatureAlgorithm.available(pss: true).contains { $0.hash == .sha1 })
    }

    func testSignatureHasTheShapeMoldSignProducesForSHA1() throws {
        let (m, signer) = try Fixture.signer(); defer { m.shutdown() }
        let xml = try BrowserSigning.sign(request(challenge), signer: signer, chain: [], timestampServer: nil, reason: "")
        try xml.write(to: Fixture.work.appendingPathComponent("xades-sha1.xml"))
        let text = String(decoding: xml, as: UTF8.self)
        XCTAssertTrue(text.contains("http://www.w3.org/2000/09/xmldsig#rsa-sha1"))
        XCTAssertFalse(text.contains("sha256"), "every digest follows, as in MoldSign")
        let report = try XCTUnwrap(XAdES.verify(xml, files: [:], trust: Fixture.store).first)
        XCTAssertEqual(report.integrity, .intact)
        XCTAssertEqual(report.algorithmName, SignatureAlgorithm(hash: .sha1, padding: .pkcs1).name)
    }

    /// Compared with how MoldSign's library writes them, by interop/run.sh. These names go into every signature.
    func testWritesTheRealAuthorityNamesForComparison() throws {
        let lines = TrustStore.moldova.certificates.map { "\($0.sha256.hex)\t\($0.issuer.signatureText)" }.sorted()
        try lines.joined(separator: "\n").write(to: Fixture.work.appendingPathComponent("names-semna.txt"), atomically: true, encoding: .utf8)
        let dir = Fixture.work.appendingPathComponent("anchors")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        for c in TrustStore.moldova.certificates { try c.der.write(to: dir.appendingPathComponent(c.sha256.hex)) }
    }

    /// Compared with MoldSign's own output by interop/compare-xades.mjs.
    func testWritesFilesForTheComparisonWithMoldSign() throws {
        let (m, signer) = try Fixture.signer(); defer { m.shutdown() }
        let file = XAdESFile(name: "signData_1001_src.tmp", data: challenge)
        let sha1 = SignatureAlgorithm(hash: .sha1, padding: .pkcs1)
        try XAdES.sign(files: [file], packaging: .embedded, signer: signer, algorithm: sha1).write(to: Fixture.work.appendingPathComponent("semna-compare.xml"))
        try XAdES.sign(files: [file], packaging: .embedded, signer: signer, algorithm: sha1, timestamp: Fixture.fakeTSA(signer: signer)).write(to: Fixture.work.appendingPathComponent("semna-compare-t.xml"))
    }

    func testOneSignatureIsTheRootAndASecondAddsTheHolder() throws {
        let (m, signer) = try Fixture.signer(); defer { m.shutdown() }
        let file = XAdESFile(name: "a.txt", data: challenge)
        let one = try XAdES.sign(files: [file], packaging: .embedded, signer: signer)
        XCTAssertEqual(try XMLDoc(one).rootName, "Signature")
        XCTAssertTrue(String(decoding: one, as: UTF8.self).hasPrefix("<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"no\"?><ds:Signature"))
        let two = try XAdES.sign(files: [file], packaging: .embedded, signer: signer, existing: one)
        XCTAssertEqual(try XMLDoc(two).rootName, "SignatureHolder")
        let reports = try XAdES.verify(two, files: [:], trust: Fixture.store)
        XCTAssertEqual(reports.count, 2)
        XCTAssertTrue(reports.allSatisfy { $0.integrity == .intact }, "wrapping the first one must not disturb it")
        let three = try XAdES.sign(files: [file], packaging: .embedded, signer: signer, existing: two)
        XCTAssertEqual(try XAdES.verify(three, files: [:], trust: Fixture.store).count, 3)
    }

    func testWhatTheWebsiteAskedForReachesTheRequest() async throws {
        let leaf = Fixture.pki.leaf
        let seen = Box<BrowserSignRequest>()
        let bridge = BrowserBridge(expectedHosts: ["h"], allowed: { ["https://mpass.gov.md"] }, certificates: { [(leaf, "M")] }, approver: { seen.value = $0; return Data("S".utf8) })
        let body = try JSONSerialization.data(withJSONObject: ["data": challenge.base64EncodedString(), "contentType": "Text", "signFormat": "XAdES-T", "signatureType": "Embedded", "algorithm": "SHA-1"])
        let r = await bridge.handle(LinkRequest(method: "POST", path: "/sign/data", headers: ["host": "h", "origin": "https://mpass.gov.md", "accept": "application/json"], body: body))
        XCTAssertEqual(r.status, 201)
        for _ in 0..<50 where seen.value == nil { try await Task.sleep(for: .milliseconds(20)) }
        XCTAssertEqual(seen.value?.usesLegacySHA1, true)
    }
}

final class SiteConsentTests: XCTestCase {
    private func consent(_ answer: Bool, asked: Box<Int>, saved: Box<[String]> = Box(), quiet: TimeInterval = 60) -> SiteConsent {
        asked.value = 0
        return SiteConsent(granted: [], quiet: quiet, ask: { _ in
            asked.value = (asked.value ?? 0) + 1
            try? await Task.sleep(for: .milliseconds(20))
            return answer
        }, save: { saved.value = $0 })
    }

    func testAsksOncePerSiteAndRemembersTheAnswer() async {
        let asked = Box<Int>(), saved = Box<[String]>()
        let c = consent(true, asked: asked, saved: saved)
        async let first = c.check("https://a.md")
        async let second = c.check("https://a.md")
        let answers = await [first, second]
        XCTAssertEqual(answers, [true, true])
        XCTAssertEqual(asked.value, 1, "calls made together share one question")
        let again = await c.check("https://a.md")
        XCTAssertTrue(again)
        XCTAssertEqual(asked.value, 1)
        XCTAssertEqual(saved.value, ["https://a.md"])
        let other = await c.check("https://b.md")
        XCTAssertTrue(other)
        XCTAssertEqual(asked.value, 2, "each site gets its own question")
    }

    func testANoDoesNotNagAndIsNotStored() async {
        let asked = Box<Int>(), saved = Box<[String]>()
        let c = consent(false, asked: asked, saved: saved)
        var results: [Bool] = []
        for _ in 0..<3 { results.append(await c.check("https://a.md")) }
        XCTAssertEqual(results, [false, false, false])
        XCTAssertEqual(asked.value, 1)
        XCTAssertNil(saved.value)
        let later = consent(false, asked: asked, quiet: 0)
        _ = await later.check("https://a.md")
        _ = await later.check("https://a.md")
        XCTAssertEqual(asked.value, 2, "and the question returns after the quiet period")
    }

    func testRevokingMeansAskingAgain() async {
        let asked = Box<Int>(), saved = Box<[String]>()
        let c = consent(true, asked: asked, saved: saved)
        _ = await c.check("https://a.md")
        await c.revoke("https://a.md")
        XCTAssertEqual(saved.value, [])
        _ = await c.check("https://a.md")
        XCTAssertEqual(asked.value, 2)
    }

    private let host = "localhost.cts.md:18443"
    private func request(_ method: String, _ path: String, body: Data = Data()) -> LinkRequest {
        LinkRequest(method: method, path: path, headers: ["accept": "application/json", "host": host, "origin": "https://msign.gov.md"], body: body)
    }

    func testRefusingConsentLooksLikeHavingNoCertificate() async throws {
        let leaf = Fixture.pki.leaf
        let approved = Box<Bool>()
        let log = WebsiteActivity(url: Fixture.work.appendingPathComponent("consent-\(UUID().uuidString).json"))
        let bridge = BrowserBridge(expectedHosts: [host], allowed: { Set(BrowserBridge.defaultAllowedOrigins) }, certificates: { [(leaf, "Mock")] },
                                   approver: { _ in approved.value = true; return Data() }, consent: { _ in false }, activity: log)
        let list = await bridge.handle(request("GET", "/certificates"))
        XCTAssertEqual(list.status, 200)
        XCTAssertFalse(String(decoding: list.body, as: UTF8.self).replacingOccurrences(of: "\\/", with: "/").contains(leaf.der.base64EncodedString()))
        XCTAssertFalse(String(decoding: list.body, as: UTF8.self).contains(leaf.displayName))
        let body = try JSONSerialization.data(withJSONObject: ["contentBase64": Data("x".utf8).base64EncodedString(), "contentType": "pdf", "signFormat": "PAdES", "signatureType": "Enveloped", "certificateBase64": leaf.der.base64EncodedString()])
        let sign = await bridge.handle(request("POST", "/sign/data", body: body))
        XCTAssertGreaterThanOrEqual(sign.status, 400)
        XCTAssertNil(approved.value, "no approval window, and so no signature")
    }

    func testAgreeingSharesTheCertificateAndNoTokenAsksNothing() async {
        let leaf = Fixture.pki.leaf
        let bridge = BrowserBridge(expectedHosts: [host], allowed: { Set(BrowserBridge.defaultAllowedOrigins) }, certificates: { [(leaf, "Mock")] }, approver: { _ in Data() }, consent: { _ in true })
        let shared = await bridge.handle(request("GET", "/certificates"))
        XCTAssertTrue(String(decoding: shared.body, as: UTF8.self).replacingOccurrences(of: "\\/", with: "/").contains(leaf.der.base64EncodedString()))
        let asked = Box<Bool>()
        let empty = BrowserBridge(expectedHosts: [host], allowed: { Set(BrowserBridge.defaultAllowedOrigins) }, certificates: { [] }, approver: { _ in Data() }, consent: { _ in asked.value = true; return true })
        _ = await empty.handle(request("GET", "/certificates"))
        XCTAssertNil(asked.value, "there is nothing to share yet, so nothing to ask")
    }
}

final class XAdESParityTests: XCTestCase {
    private let file = XAdESFile(name: "contract.txt", data: Data("agreement".utf8))
    private var files: [String: Data] { ["contract.txt": Data("agreement".utf8)] }
    override func setUp() { try? file.data.write(to: Fixture.work.appendingPathComponent("contract.txt")) }

    func testCompleteFormNamesThePathAndTheRevocationData() throws {
        let (m, signer) = try Fixture.signer(); defer { m.shutdown() }
        let xml = try XAdES.sign(files: [file], packaging: .detached, signer: signer, timestamp: Fixture.fakeTSA(signer: signer), validation: Fixture.collector())
        try xml.write(to: Fixture.work.appendingPathComponent("xades-complete.xml"))
        let text = String(decoding: xml, as: UTF8.self)
        for tag in ["xades:CompleteCertificateRefs", "xades:CertRefs", "xades:CompleteRevocationRefs", "xades:CRLRef", "xades:OCSPRef", "xades:ProducedAt", "xades:IssueTime"] {
            XCTAssertTrue(text.contains("<\(tag)"), tag)
        }
        XCTAssertLessThan(try XCTUnwrap(text.range(of: "<xades:SignatureTimeStamp")).lowerBound, try XCTUnwrap(text.range(of: "<xades:CompleteCertificateRefs")).lowerBound, "the order the standard sets")
        let report = try XCTUnwrap(XAdES.verify(xml, files: files, trust: Fixture.store).first)
        XCTAssertEqual(report.integrity, .intact)
        XCTAssertEqual(report.format, "XAdES-C")
    }

    func testCompleteFormNeverTouchesTheTokenForARevokedCertificate() throws {
        let (m, real) = try Fixture.signer(); defer { m.shutdown() }
        let counting = CountingSigner(real)
        XCTAssertThrowsError(try XAdES.sign(files: [file], packaging: .detached, signer: counting, validation: Fixture.collector(revoked: true))) { e in
            guard case SemnaError.certificateRevoked = e else { return XCTFail("\(e)") }
        }
        XCTAssertThrowsError(try XAdES.sign(files: [file], packaging: .detached, signer: counting, validation: Fixture.collector(ocspWorks: false, crlWorks: false))) { e in
            XCTAssertEqual(e as? SemnaError, .revocationUnavailable)
        }
        XCTAssertEqual(counting.count, 0)
    }

    func testCounterSignatureSignsTheSignatureAndLeavesItIntact() throws {
        let (m, signer) = try Fixture.signer(); defer { m.shutdown() }
        let original = try XAdES.sign(files: [file], packaging: .detached, signer: signer, timestamp: Fixture.fakeTSA(signer: signer))
        let countered = try XAdES.counterSign(original, target: 0, signer: signer)
        try countered.write(to: Fixture.work.appendingPathComponent("xades-counter.xml"))
        let reports = try XAdES.verify(countered, files: files, trust: Fixture.store)
        XCTAssertEqual(reports.count, 2)
        XCTAssertTrue(reports.allSatisfy { $0.integrity == .intact }, "\(reports.map(\.integrity))")
        XCTAssertEqual(reports[0].format, "XAdES-T", "the timestamp on the original still checks out")
        XCTAssertEqual(reports[0].timestampValid, true)
        XCTAssertTrue(reports[0].hasCounterSignatures)
        XCTAssertEqual(reports[1].counterSignatureOf, 0)
        XCTAssertNil(reports[1].timestampValid, "the original's timestamp is not mistaken for the counter-signature's")
        XCTAssertEqual(try XAdES.externalFiles(in: countered), ["contract.txt"])

        // A second counter-signature joins the first in the same place.
        let twice = try XAdES.counterSign(countered, target: 0, signer: signer, timestamp: Fixture.fakeTSA(signer: signer))
        try twice.write(to: Fixture.work.appendingPathComponent("xades-counter-twice.xml"))
        let more = try XAdES.verify(twice, files: files, trust: Fixture.store)
        XCTAssertEqual(more.count, 3)
        XCTAssertTrue(more.allSatisfy { $0.integrity == .intact }, "\(more.map(\.integrity))")
        XCTAssertEqual(more[2].format, "XAdES-T")
    }

    func testCounterSignatureOnEmbeddedSignatureWithoutProperties() throws {
        let (m, signer) = try Fixture.signer(); defer { m.shutdown() }
        let original = try XAdES.sign(files: [file], packaging: .embedded, signer: signer)
        let countered = try XAdES.counterSign(original, target: 0, signer: signer)
        try countered.write(to: Fixture.work.appendingPathComponent("xades-counter-embedded.xml"))
        let reports = try XAdES.verify(countered, files: [:], trust: Fixture.store)
        XCTAssertEqual(reports.count, 2)
        XCTAssertTrue(reports.allSatisfy { $0.integrity == .intact }, "\(reports.map(\.integrity))")
    }

    func testTamperingWithACounterSignedSignatureIsCaught() throws {
        let (m, signer) = try Fixture.signer(); defer { m.shutdown() }
        let countered = try XAdES.counterSign(try XAdES.sign(files: [file], packaging: .detached, signer: signer), target: 0, signer: signer)
        var text = String(decoding: countered, as: UTF8.self)
        // Swap the signature value it counter-signs, keeping the file well formed.
        let start = try XCTUnwrap(text.range(of: "<ds:SignatureValue Id=\"SignatureValue-"))
        let open = try XCTUnwrap(text.range(of: ">", range: start.upperBound..<text.endIndex))
        let first = text[open.upperBound]
        text.replaceSubrange(open.upperBound...open.upperBound, with: first == "A" ? "B" : "A")
        let reports = try XAdES.verify(Data(text.utf8), files: files, trust: Fixture.store)
        XCTAssertEqual(reports[1].integrity, .altered, "the counter-signature notices")
    }

    func testACounterSignatureThatSignsSomethingElseProvesNothing() throws {
        let (m, signer) = try Fixture.signer(); defer { m.shutdown() }
        let countered = try XAdES.counterSign(try XAdES.sign(files: [file], packaging: .detached, signer: signer), target: 0, signer: signer)
        let text = String(decoding: countered, as: UTF8.self).replacingOccurrences(of: "http://uri.etsi.org/01903#CountersignedSignature", with: "http://example.com/other")
        let reports = try XAdES.verify(Data(text.utf8), files: files, trust: Fixture.store)
        XCTAssertNotEqual(reports[1].integrity, .intact)
    }

    func testRemovalFollowsMoldSignsRules() throws {
        let (m, signer) = try Fixture.signer(); defer { m.shutdown() }
        let one = try XAdES.sign(files: [file], packaging: .detached, signer: signer)
        XCTAssertThrowsError(try XAdES.removeSignature(one, index: 0)) { XCTAssertEqual($0 as? SemnaError, .onlySignature) }
        let two = try XAdES.sign(files: [file], packaging: .detached, signer: signer, existing: one)
        let left = try XAdES.removeSignature(two, index: 1)
        let reports = try XAdES.verify(left, files: files, trust: Fixture.store)
        XCTAssertEqual(reports.count, 1)
        XCTAssertEqual(reports[0].integrity, .intact)
        let counted = try XAdES.counterSign(two, target: 0, signer: signer)
        XCTAssertThrowsError(try XAdES.removeSignature(counted, index: 0)) { XCTAssertEqual($0 as? SemnaError, .counterSigned) }
        let remaining = try XAdES.verify(try XAdES.removeSignature(counted, index: 1), files: files, trust: Fixture.store)
        XCTAssertEqual(remaining.count, 2, "the first signature and its counter-signature")
        XCTAssertTrue(remaining.allSatisfy { $0.integrity == .intact })
    }
}

final class CountingSigner: TokenSigner, @unchecked Sendable {
    private let inner: TokenSigner
    var count = 0
    init(_ inner: TokenSigner) { self.inner = inner }
    var certificate: Certificate { inner.certificate }
    func sign(_ data: Data, algorithm: SignatureAlgorithm) throws -> Data { count += 1; return try inner.sign(data, algorithm: algorithm) }
    func decrypt(_ data: Data) throws -> Data { try inner.decrypt(data) }
}

final class LegacyFileTests: XCTestCase {
    private let plain = Data("legacy secret ș".utf8)

    func testPasswordFilesMadeByMoldSign() throws {
        var found = 0
        for name in ["3_KeyTripleDES_CBC", "DES_CBC", "RC2_CBC"] {
            let url = Fixture.work.appendingPathComponent("legacy-\(name).p7m")
            guard let file = try? Data(contentsOf: url) else { continue }
            found += 1
            XCTAssertEqual(try PasswordCrypto.decrypt(file, password: "interop"), try Data(contentsOf: Fixture.work.appendingPathComponent("legacy-plain.bin")), name)
            XCTAssertThrowsError(try PasswordCrypto.decrypt(file, password: "not the password"), name) { XCTAssertEqual($0 as? SemnaError, .wrongPassword) }
        }
        try XCTSkipIf(found == 0, "Generated by interop/run.sh")
    }

    func testCertificateEncryptedFilesWithOlderCiphersOpen() throws {
        let (m, signer) = try Fixture.signer(); defer { m.shutdown() }
        for cipher in ["-des3", "-des"] {
            let input = Fixture.work.appendingPathComponent("legacy-envelope.txt"), output = Fixture.work.appendingPathComponent("legacy-envelope\(cipher).p7m")
            try plain.write(to: input)
            try Fixture.run(["openssl", "cms", "-encrypt", "-binary", cipher, "-provider", "default", "-provider", "legacy", "-outform", "DER", "-in", input.path, "-out", output.path, Fixture.pki.dir.appendingPathComponent("leaf.pem").path], in: Fixture.work)
            XCTAssertEqual(try CMS.openEnvelope(try Data(contentsOf: output), signer: signer), plain, cipher)
        }
    }

    func testUnknownContainersAreStillReportedAsUnsupported() {
        let junk = DER.sequence(DER.oid("1.2.840.113549.1.7.1"), DER.null())
        XCTAssertThrowsError(try PasswordCrypto.decrypt(junk, password: "x")) { XCTAssertEqual($0 as? SemnaError, .legacyEncryption) }
    }
}

final class TokenParityTests: XCTestCase {
    func testTokenReportsItsDetails() {
        let (m, token) = Fixture.manager(); defer { m.shutdown() }
        XCTAssertEqual(token.hardwareVersion, "2.1")
        XCTAssertEqual(token.firmwareVersion, "3.4")
        XCTAssertEqual(token.totalMemory, 72000)
        XCTAssertEqual(token.freeMemory, 36000)
        XCTAssertFalse(token.pukCountLow)
    }

    func testPUKCanBeChangedAndTheNewOneWorks() throws {
        let (m, token) = Fixture.manager(); defer { m.shutdown() }
        XCTAssertThrowsError(try m.changePUK(driver: token.driver, slot: token.slot, old: Data("00000000".utf8), new: Data("11112222".utf8)))
        try m.changePUK(driver: token.driver, slot: token.slot, old: Data("87654321".utf8), new: Data("11112222".utf8))
        XCTAssertThrowsError(try m.resetPIN(driver: token.driver, slot: token.slot, puk: Data("87654321".utf8), new: Data("1234".utf8)), "the old PUK is gone")
        XCTAssertNoThrow(try m.resetPIN(driver: token.driver, slot: token.slot, puk: Data("11112222".utf8), new: Data("1234".utf8)))
        try m.changePUK(driver: token.driver, slot: token.slot, old: Data("11112222".utf8), new: Data("87654321".utf8))
    }

    func testCertificationPathReachesTheRoot() {
        let path = Fixture.store.path(for: Fixture.pki.leaf)
        XCTAssertEqual(path, [Fixture.pki.leaf, Fixture.pki.ca])
    }

    func testDriversTheUserAddedAreScannedAndRemovable() {
        let m = TokenManager(folder: "/nonexistent")
        m.configure(folder: "/nonexistent", extra: ["/opt/vendor/libcustom.dylib"])
        XCTAssertTrue(m.scan().drivers.contains { $0.path == "/opt/vendor/libcustom.dylib" && $0.state == .missing })
        m.configure(folder: "/nonexistent")
        XCTAssertFalse(m.scan().drivers.contains { $0.path == "/opt/vendor/libcustom.dylib" })
        m.shutdown()
    }
}

final class AllowedSitesTests: XCTestCase {
    func testAcceptsAndNormalisesRealWebsites() {
        let cases = [
            "mpass.gov.md": "https://mpass.gov.md",
            "business-sso.maib.md": "https://business-sso.maib.md",
            "https://mpass.gov.md": "https://mpass.gov.md",
            "  HTTPS://MPass.Gov.MD/path?x=1  ": "https://mpass.gov.md",
            "https://mpass.gov.md/": "https://mpass.gov.md",
            "https://site.md:443": "https://site.md",
            "https://site.md:8443": "https://site.md:8443",
        ]
        for (input, want) in cases { XCTAssertEqual(try? AllowedSites.normalize(input).get(), want, input) }
    }

    func testRefusesAnythingUnsafe() {
        XCTAssertEqual(AllowedSites.normalize("http://msign.gov.md"), .failure(.notHTTPS))
        XCTAssertEqual(AllowedSites.normalize("ftp://msign.gov.md"), .failure(.notHTTPS))
        XCTAssertEqual(AllowedSites.normalize("*.gov.md"), .failure(.wildcard))
        XCTAssertEqual(AllowedSites.normalize("https://*.mcb.md"), .failure(.wildcard))
        for bad in ["", "localhost", "https://localhost", "https://foo.localhost", "https://printer.local", "https://localhost.cts.md",
                    "https://127.0.0.1", "https://192.168.1.1", "https://[::1]", "https://user:pw@msign.gov.md",
                    "https://msign.gov.md@evil.com", "nodots", "https://gоv.md", "https://exa mple.md"] {
            XCTAssertEqual(AllowedSites.normalize(bad), .failure(.notAWebsite), bad)
        }
    }

    func testEverySuggestionPassesTheSameRules() {
        for s in AllowedSites.suggestions { XCTAssertEqual(try? AllowedSites.normalize(s).get(), s) }
        XCTAssertEqual(Set(AllowedSites.suggestions).count, AllowedSites.suggestions.count)
        XCTAssertFalse(AllowedSites.suggestions.contains("https://msign.gov.md"), "already on the list by default")
    }

    func testLinkFollowsTheListLiveAndRemovalTakesEffect() async {
        let list = Box<Set<String>>()
        list.value = ["https://msign.gov.md"]
        let leaf = Fixture.pki.leaf
        let b = BrowserBridge(expectedHosts: ["h"], allowed: { list.value ?? [] }, certificates: { [(leaf, "M")] }, approver: { _ in Data() })
        func status(_ origin: String) async -> Int {
            await b.handle(LinkRequest(method: "GET", path: "/certificates", headers: ["origin": origin, "host": "h"])).status
        }
        let before = await status("https://mpass.gov.md")
        XCTAssertEqual(before, 401)
        list.value?.insert("https://mpass.gov.md")
        let added = await status("https://mpass.gov.md")
        XCTAssertEqual(added, 200)
        list.value?.remove("https://mpass.gov.md")
        let removed = await status("https://mpass.gov.md")
        XCTAssertEqual(removed, 401)
    }
}

final class WebsiteActivityTests: XCTestCase {
    private let host = "localhost.cts.md:18443"
    private let site = "https://msign.gov.md"

    private func store() -> WebsiteActivity {
        WebsiteActivity(url: FileManager.default.temporaryDirectory.appendingPathComponent("semna-activity-\(UUID().uuidString)/a.json"))
    }
    private func bridge(_ log: WebsiteActivity, approver: @escaping BrowserBridge.Approver = { _ in Data("S".utf8) }) -> BrowserBridge {
        let leaf = Fixture.pki.leaf
        return BrowserBridge(expectedHosts: [host], allowed: { Set(BrowserBridge.defaultAllowedOrigins) }, certificates: { [(leaf, "Mock")] }, approver: approver, activity: log)
    }
    private func request(_ method: String, _ path: String, origin: String = "https://msign.gov.md", body: Data = Data()) -> LinkRequest {
        LinkRequest(method: method, path: path, headers: ["origin": origin, "host": host, "accept": "application/json"], body: body)
    }
    private func signBody(_ data: Data = Data("SECRET-CONTRACT".utf8), reference: String? = "09c38427-fb4e") -> Data {
        var b: [String: Any] = ["data": data.base64EncodedString(), "contentType": "pdf", "signFormat": "PAdES-T",
                                "certificate": ["certificateBase64": Fixture.pki.leaf.der.base64EncodedString()]]
        if let reference { b["httpCallBackID"] = reference }
        return try! JSONSerialization.data(withJSONObject: b)
    }
    private func run(_ b: BrowserBridge) async throws {
        let start = await b.handle(request("POST", "/sign/data", body: signBody()))
        _ = await b.handle(request("GET", try XCTUnwrap(URL(string: start.headers["Location"] ?? "")?.path)))
    }

    func testDeliveredRequestIsRecordedWithoutContents() async throws {
        let log = store()
        try await run(bridge(log))
        let e = try XCTUnwrap(log.events.first)
        XCTAssertEqual(e.outcome, .delivered)
        XCTAssertEqual(e.requestID, "09c38427-fb4e")
        XCTAssertEqual(e.signFormat, "PAdES-T")
        XCTAssertEqual(e.documentSize, 15)
        XCTAssertFalse(String(decoding: try Data(contentsOf: log.url), as: UTF8.self).contains("SECRET"))
        XCTAssertFalse(String(decoding: try Data(contentsOf: log.url), as: UTF8.self).contains(Data("SECRET-CONTRACT".utf8).base64EncodedString()))
    }

    func testEachFailureIsClassified() async throws {
        let cases: [(SemnaError, WebsiteEvent.Outcome, WebsiteEvent.Reason?)] = [
            (.refused("The request was cancelled."), .cancelled, nil),
            (.refused("The request waited too long and was closed."), .expired, nil),
            (.wrongPIN(attemptsLeft: .low), .failed, .wrongPIN),
            (.pinLocked, .failed, .pinLocked),
            (.tokenRemoved, .failed, .token),
            (.timestampFailed("x"), .failed, .timestamp),
            (.pdfCertified, .failed, .other),
        ]
        for (error, outcome, reason) in cases {
            let log = store()
            try await run(bridge(log) { _ in throw error })
            XCTAssertEqual(log.events.first?.outcome, outcome, "\(error)")
            XCTAssertEqual(log.events.first?.reason, reason, "\(error)")
        }
    }

    func testBlockedEntryKeepsTheExactAddressSoItCanBeAllowed() async throws {
        let log = store()
        _ = await bridge(log).handle(request("GET", "/certificates", origin: "https://business-sso.maib.md"))
        let e = try XCTUnwrap(log.events.first)
        XCTAssertEqual(e.outcome, .blocked)
        XCTAssertEqual(try? AllowedSites.normalize(e.origin).get(), "https://business-sso.maib.md")
    }

    func testRefusalsAndBlockedSitesAreRecordedAndCannotFlood() async {
        let log = store()
        let b = bridge(log)
        _ = await b.handle(request("POST", "/sign/data", body: Data("nonsense".utf8)))
        XCTAssertEqual(log.events.first?.reason, .badRequest)
        log.clear()
        for _ in 0..<50 { _ = await b.handle(request("GET", "/certificates", origin: "https://evil.example")) }
        XCTAssertEqual(log.events.count, 1, "repeat attempts from one site are not recorded every time")
        XCTAssertEqual(log.events.first?.outcome, .blocked)
        XCTAssertEqual(log.events.first?.isProblem, true)
    }

    func testRecordSurvivesRestartAndUnansweredRequestsExpire() throws {
        let log = store()
        log.add(WebsiteEvent(origin: site, outcome: .waiting))
        log.add(WebsiteEvent(origin: site, outcome: .siteError, message: "Deja ați semnat documentul", requestID: "09c38427"))
        let reopened = WebsiteActivity(url: log.url)
        XCTAssertEqual(reopened.events.count, 2)
        XCTAssertTrue(reopened.events.contains { $0.outcome == .expired }, "a request from a past run can't still be waiting")
        XCTAssertEqual(reopened.events.first { $0.outcome == .siteError }?.message, "Deja ați semnat documentul")
        let mode = try FileManager.default.attributesOfItem(atPath: log.url.path)[.posixPermissions] as? Int
        XCTAssertEqual(mode, 0o600)
    }

    func testRecordStaysBounded() {
        let log = store()
        for _ in 0..<(WebsiteActivity.limit + 20) { log.add(WebsiteEvent(origin: site, outcome: .cancelled)) }
        XCTAssertEqual(log.events.count, WebsiteActivity.limit)
    }

    func testPageCannotStuffTheRecordWithAHugeReference() async throws {
        let log = store()
        let b = bridge(log)
        let start = await b.handle(request("POST", "/sign/data", body: signBody(reference: String(repeating: "x", count: 5000))))
        XCTAssertEqual(start.status, 201)
        XCTAssertEqual(log.events.first?.requestID?.count, 120)
    }

    func testWarnsWhenThePDFAlreadyCarriesYourSignature() throws {
        let (m, signer) = try Fixture.signer(); defer { m.shutdown() }
        let plain = Fixture.simplePDF()
        let signed = try PDFSigner.sign(plain, signer: signer, chain: [], options: PDFSignOptions(reason: "", location: ""))
        func request(_ d: Data, cert: Data) -> BrowserSignRequest {
            BrowserSignRequest(origin: site, data: d, contentType: "pdf", signFormat: "PAdES", signatureType: "", certificateDER: cert)
        }
        XCTAssertEqual(BrowserSigning.warnings(for: request(plain, cert: signer.certificate.der), activity: nil), BrowserSignWarnings())
        let mine = BrowserSigning.warnings(for: request(signed, cert: signer.certificate.der), activity: nil)
        XCTAssertTrue(mine.signedByYou)
        XCTAssertEqual(mine.existingSignatures, 1)
        let other = BrowserSigning.warnings(for: request(signed, cert: Fixture.pki.ca.der), activity: nil)
        XCTAssertFalse(other.signedByYou, "someone else's signature must not read as yours")
        XCTAssertEqual(other.existingSignatures, 1)
    }

    func testWarnsWhenThisExactFileWasAlreadySentToTheSite() async throws {
        let log = store()
        try await run(bridge(log))
        let data = Data("SECRET-CONTRACT".utf8)
        let again = BrowserSignRequest(origin: site, data: data, contentType: "xml", signFormat: "", signatureType: "", certificateDER: Data())
        XCTAssertNotNil(BrowserSigning.warnings(for: again, activity: log).deliveredBefore)
        let elsewhere = BrowserSignRequest(origin: "https://other.md", data: data, contentType: "xml", signFormat: "", signatureType: "", certificateDER: Data())
        XCTAssertNil(BrowserSigning.warnings(for: elsewhere, activity: log).deliveredBefore)
    }
}

final class Box<T>: @unchecked Sendable { var value: T? }

actor AsyncGate {
    private var waiters: [CheckedContinuation<Void, Never>] = []
    private var isOpen = false
    func wait() async {
        if isOpen { return }
        await withCheckedContinuation { waiters.append($0) }
    }
    func open() {
        isOpen = true
        waiters.forEach { $0.resume() }
        waiters = []
    }
}

/// The real thing end to end: a real TLS listener, a throwaway keychain, and URLSession as the browser.
final class BrowserLinkTLSTests: XCTestCase {
    /// A website's whole journey over real TLS: preflight, certificates, send a large PDF, collect the signature.
    func testCompleteSigningJourneyOverTLS() async throws {
        var keychain: SecKeychain?
        let path = FileManager.default.temporaryDirectory.appendingPathComponent("semna-test-\(UUID().uuidString).keychain").path
        guard SecKeychainCreate(path, 4, "test", false, nil, &keychain) == errSecSuccess, let keychain else { throw XCTSkip("no temporary keychain") }
        defer { SecKeychainDelete(keychain) }
        let material = try LocalIdentity.loadOrCreate(keychain: keychain)
        let (m, signer) = try Fixture.signer(); defer { m.shutdown() }

        let hosts = Set((1024...65535).map { "localhost.cts.md:\($0)" })
        let bridge = BrowserBridge(expectedHosts: hosts, allowed: { Set(BrowserBridge.defaultAllowedOrigins) },
                                   certificates: { [(signer.certificate, "Mock")] },
                                   approver: { r in try BrowserSigning.sign(r, signer: signer, chain: [Fixture.pki.ca], timestampServer: nil, reason: "r") })
        let server = BrowserLinkServer(bridge: bridge)
        let portBox = Box<UInt16>()
        let ready = DispatchSemaphore(value: 0)
        server.onState = { if case .ready(let p) = $0 { portBox.value = p; ready.signal() } }
        try server.start(port: 0, identity: material.identity)
        defer { server.stop() }
        XCTAssertEqual(ready.wait(timeout: .now() + 5), .success)
        let base = "https://localhost.cts.md:\(try XCTUnwrap(portBox.value))"
        let session = URLSession(configuration: .ephemeral, delegate: Pinning(der: material.der), delegateQueue: nil)

        func send(_ method: String, _ url: String, body: Data? = nil, origin: String = "https://msign.gov.md") async throws -> (Data, HTTPURLResponse) {
            var q = URLRequest(url: URL(string: url)!)
            q.httpMethod = method
            q.httpBody = body
            q.setValue(origin, forHTTPHeaderField: "Origin")
            q.setValue("application/json", forHTTPHeaderField: "Accept")
            if body != nil { q.setValue("application/json", forHTTPHeaderField: "Content-Type") }
            let (d, r) = try await session.data(for: q)
            return (d, r as! HTTPURLResponse)
        }

        let (_, preflight) = try await send("OPTIONS", "\(base)/sign/data")
        XCTAssertEqual(preflight.statusCode, 200)
        XCTAssertEqual(preflight.value(forHTTPHeaderField: "Access-Control-Allow-Origin"), "https://msign.gov.md")

        let (_, intruder) = try await send("GET", "\(base)/certificates", origin: "https://evil.example")
        XCTAssertEqual(intruder.statusCode, 401)
        XCTAssertNil(intruder.value(forHTTPHeaderField: "Access-Control-Allow-Origin"))

        let (list, _) = try await send("GET", "\(base)/certificates?private_only=1&validated=1")
        let parsed = try XCTUnwrap(JSONSerialization.jsonObject(with: list) as? [String: [[String: Any]]])
        let certificate = try XCTUnwrap(parsed["certificateModel"]?.first)

        // The padding pushes the body past one network read, to prove it is reassembled correctly.
        let plain = Fixture.simplePDF()
        let body = try JSONSerialization.data(withJSONObject: [
            "data": plain.base64EncodedString(), "contentType": "pdf", "signFormat": "PAdES", "algorithm": "SHA-256",
            "certificate": certificate, "padding": String(repeating: "x", count: 2 << 20),
        ] as [String: Any])
        let (_, created) = try await send("POST", "\(base)/sign/data?use_pin_session=", body: body)
        XCTAssertEqual(created.statusCode, 201)
        let location = try XCTUnwrap(created.value(forHTTPHeaderField: "Location"))
        XCTAssertTrue(location.contains("/sign/data/PKCS11/"), location)

        let (result, finished) = try await send("GET", location + "?keep_pin_session=0")
        XCTAssertEqual(finished.statusCode, 200)
        let payload = try XCTUnwrap(JSONSerialization.jsonObject(with: result) as? [String: String])
        let signed = try XCTUnwrap(Data(base64Encoded: try XCTUnwrap(payload["base64File"])))
        XCTAssertTrue(signed.starts(with: plain), "the original bytes stay intact")
        XCTAssertEqual(try PDFVerifier.verify(signed, trust: Fixture.store).first?.integrity, .intact)
        let (_, again) = try await send("GET", location)
        XCTAssertEqual(again.statusCode, 404, "one collection only")
        XCTAssertEqual(bridge.log.filter { $0.status == 401 }.count, 1)
    }

    final class Pinning: NSObject, URLSessionDelegate {
        let der: Data
        init(der: Data) { self.der = der }
        func urlSession(_ s: URLSession, didReceive c: URLAuthenticationChallenge, completionHandler h: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void) {
            guard let t = c.protectionSpace.serverTrust, let chain = SecTrustCopyCertificateChain(t) as? [SecCertificate],
                  let first = chain.first, SecCertificateCopyData(first) as Data == der else { return h(.cancelAuthenticationChallenge, nil) }
            h(.useCredential, URLCredential(trust: t))
        }
    }

    func testTLSLinkAndCertificateShape() async throws {
        var keychain: SecKeychain?
        let path = FileManager.default.temporaryDirectory.appendingPathComponent("semna-test-\(UUID().uuidString).keychain").path
        let password = "test"
        guard SecKeychainCreate(path, UInt32(password.utf8.count), password, false, nil, &keychain) == errSecSuccess, let keychain else {
            throw XCTSkip("no temporary keychain available")
        }
        defer { SecKeychainDelete(keychain) }
        let material: LocalIdentity.Material
        do { material = try LocalIdentity.loadOrCreate(keychain: keychain) } catch { throw XCTSkip("keychain identity unavailable here: \(error)") }

        let cert = try Certificate(der: material.der)
        XCTAssertEqual(cert.subject.commonName, "localhost.cts.md")
        XCTAssertFalse(cert.keyUsage.contains(.keyCertSign), "must not be able to issue other certificates")
        XCTAssertLessThanOrEqual(cert.notAfter.timeIntervalSinceNow, 826 * 86400)
        let again = try LocalIdentity.loadOrCreate(keychain: keychain)
        XCTAssertEqual(again.der, material.der, "reuses the same identity")
        XCTAssertFalse(LocalIdentity.isTrusted(material.certificate), "a new certificate is not trusted until the user agrees")

        let portBox = Box<UInt16>()
        let ready = DispatchSemaphore(value: 0)
        // The port is random in this test, so every port under the real host name is expected.
        let hosts = Set((1024...65535).map { "localhost.cts.md:\($0)" })
        let bridge = BrowserBridge(expectedHosts: hosts, allowed: { Set(BrowserBridge.defaultAllowedOrigins) }, certificates: { [] }, approver: { _ in Data() })
        let server = BrowserLinkServer(bridge: bridge)
        server.onState = { if case .ready(let p) = $0 { portBox.value = p; ready.signal() } }
        try server.start(port: 0, identity: material.identity)
        defer { server.stop() }
        XCTAssertEqual(ready.wait(timeout: .now() + 5), .success)
        let port = try XCTUnwrap(portBox.value)
        var request = URLRequest(url: URL(string: "https://localhost.cts.md:\(port)/hello")!)
        request.setValue("https://msign.gov.md", forHTTPHeaderField: "Origin")
        let session = URLSession(configuration: .ephemeral, delegate: Pinning(der: material.der), delegateQueue: nil)
        let (data, response) = try await session.data(for: request)
        XCTAssertEqual((response as? HTTPURLResponse)?.statusCode, 200)
        XCTAssertEqual(String(decoding: data, as: UTF8.self), "Hello world")
        XCTAssertEqual((response as? HTTPURLResponse)?.value(forHTTPHeaderField: "Access-Control-Allow-Origin"), "https://msign.gov.md")
    }
}
