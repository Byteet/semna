import CoreGraphics
import Foundation
import PDFKit
import ImageIO
import Security
import XCTest
@testable import SemnaCore

/// Collects reported steps from any thread.
final class StepLog: @unchecked Sendable {
    private let lock = NSLock()
    private var steps: [SigningStep] = []
    var value: [SigningStep] { lock.lock(); defer { lock.unlock() }; return steps }
    var report: SigningProgress { { step in self.lock.lock(); self.steps.append(step); self.lock.unlock() } }
}

final class UpdateCheckTests: XCTestCase {
    func testVersionsCompareByNumberNotText() throws {
        let v = { (s: String) in SemanticVersion(s)! }
        XCTAssertLessThan(v("1.9.0"), v("1.10.0"))
        XCTAssertLessThan(v("1.0.0"), v("1.0.1"))
        XCTAssertEqual(v("1.1"), v("1.1.0"))
        XCTAssertEqual(v("v2.0.0"), v("2.0.0"))
        XCTAssertLessThan(v("1.1.0-beta.2"), v("1.1.0-beta.10"))
        XCTAssertLessThan(v("1.1.0-beta"), v("1.1.0"))
        XCTAssertLessThan(v("1.1.0-1"), v("1.1.0-alpha"))
        XCTAssertFalse(v("1.1.0") < v("1.1.0-rc.1"))
        XCTAssertNil(SemanticVersion(""))
        XCTAssertNil(SemanticVersion("1..2"))
        XCTAssertNil(SemanticVersion("latest"))
        XCTAssertEqual(v("1.1.0").short, "1.1")
        XCTAssertEqual(v("1.1.2").short, "1.1.2")
        XCTAssertEqual(v("2.0").short, "2.0")
    }

    func testFeedOffersOnlyNewerVersionsWithSafeLinks() throws {
        let newer = Data(#"{"version":"1.1.0","url":"https://semna.md/#download","notes":{"en":"Faster","ro":"Mai rapid","ru":"Быстрее"},"minimumSystem":"15.0","sha256":"ab"}"#.utf8)
        guard case .available(let release, let version) = try UpdateCheck.evaluate(newer, current: "1.0.0") else { return XCTFail("1.1.0 is newer") }
        XCTAssertEqual(version.short, "1.1")
        XCTAssertEqual(release.downloadURL?.absoluteString, "https://semna.md/#download")
        XCTAssertEqual(release.notes(in: "ro"), "Mai rapid")
        XCTAssertEqual(release.notes(in: "de"), "Faster")
        XCTAssertEqual(try UpdateCheck.evaluate(newer, current: "1.1.0"), .upToDate)
        XCTAssertEqual(try UpdateCheck.evaluate(newer, current: "1.2.0"), .upToDate, "a development build newer than the release")
        XCTAssertEqual(try UpdateCheck.evaluate(newer, current: "dev"), .upToDate)

        // What the site serves before the first release.
        let nothing = Data(#"{"version":null,"url":null,"notes":null,"minimumSystem":null,"sha256":null}"#.utf8)
        XCTAssertEqual(try UpdateCheck.evaluate(nothing, current: "1.0.0"), .upToDate)

        // Never a link to anywhere else, nor anything but https.
        for url in ["http://semna.md/", "https://semna.md.evil.example/", "file:///Applications", "javascript:alert(1)"] {
            let data = Data(#"{"version":"9.0.0","url":"\#(url)"}"#.utf8)
            XCTAssertEqual(try UpdateCheck.evaluate(data, current: "1.0.0"), .upToDate, url)
        }
        XCTAssertThrowsError(try UpdateCheck.evaluate(Data("<html>".utf8), current: "1.0.0"))
    }

    func testSystemRequirementAndSchedule() {
        let r = LatestRelease(version: "2.0.0", url: "https://semna.md/", minimumSystem: "27.0")
        XCTAssertTrue(r.needsNewerSystem(than: OperatingSystemVersion(majorVersion: 15, minorVersion: 4, patchVersion: 0)))
        XCTAssertFalse(r.needsNewerSystem(than: OperatingSystemVersion(majorVersion: 27, minorVersion: 0, patchVersion: 1)))
        let now = Date()
        XCTAssertTrue(UpdateCheck.isDue(lastCheck: nil, now: now))
        XCTAssertFalse(UpdateCheck.isDue(lastCheck: now.addingTimeInterval(-3600), now: now))
        XCTAssertTrue(UpdateCheck.isDue(lastCheck: now.addingTimeInterval(-25 * 3600), now: now))
        XCTAssertTrue(UpdateCheck.isDue(lastCheck: now.addingTimeInterval(7 * 24 * 3600), now: now), "a clock set back")
    }
}

final class SignedCopiesTests: XCTestCase {
    func testCopiesNeverOverwriteAndSkipTheSameFolder() throws {
        let fm = FileManager.default
        let root = fm.temporaryDirectory.appendingPathComponent("semna-copies-\(UUID().uuidString)")
        defer { try? fm.removeItem(at: root) }
        let out = root.appendingPathComponent("out"), archive = root.appendingPathComponent("archive")
        try fm.createDirectory(at: out, withIntermediateDirectories: true)
        try fm.createDirectory(at: archive, withIntermediateDirectories: true)
        let signed = out.appendingPathComponent("contract-signed.pdf")
        try Data("one".utf8).write(to: signed)

        let first = try SignedCopies.copy(signed, into: archive)
        XCTAssertEqual(first?.lastPathComponent, "contract-signed.pdf")
        try Data("two".utf8).write(to: signed)
        let second = try SignedCopies.copy(signed, into: archive)
        XCTAssertEqual(second?.lastPathComponent, "contract-signed-2.pdf")
        XCTAssertEqual(try Data(contentsOf: archive.appendingPathComponent("contract-signed.pdf")), Data("one".utf8), "the earlier copy is untouched")
        XCTAssertEqual(try SignedCopies.copy(signed, into: archive)?.lastPathComponent, "contract-signed-3.pdf")
        XCTAssertEqual(try Data(contentsOf: signed), Data("two".utf8), "the signed file itself stays where it was")

        let noExtension = out.appendingPathComponent("README")
        try Data().write(to: noExtension)
        XCTAssertEqual(try SignedCopies.copy(noExtension, into: archive)?.lastPathComponent, "README")
        XCTAssertEqual(try SignedCopies.copy(noExtension, into: archive)?.lastPathComponent, "README-2")

        let alreadyThere = archive.appendingPathComponent("saved-here.xml")
        try Data("x".utf8).write(to: alreadyThere)
        XCTAssertNil(try SignedCopies.copy(alreadyThere, into: archive), "a file saved into the folder is not copied beside itself")
        XCTAssertThrowsError(try SignedCopies.copy(signed, into: root.appendingPathComponent("missing")))
    }
}

final class SigningProgressTests: XCTestCase {
    func testPDFReportsEachStageInOrder() throws {
        let (m, token) = Fixture.manager(); defer { m.shutdown() }
        let ref = Fixture.ref(token)
        let log = StepLog()
        try m.verifyPIN(ref, pin: Data("1234".utf8), progress: log.report)
        let signer = try m.signer(for: ref, pin: Data("1234".utf8))
        var o = PDFSignOptions(reason: "Test", location: "")
        o.progress = log.report
        o.longTerm = Fixture.collector()
        o.timestampTrust = Fixture.store
        _ = try PDFSigner.sign(Fixture.simplePDF(), signer: signer, chain: [Fixture.pki.ca], options: o, timestamp: Fixture.fakeTSA(signer: signer))
        XCTAssertEqual(log.value, [.connecting, .checkingPIN, .signing, .timestamp, .longTerm])
    }

    func testXAdESAndCAdESReportTheirStages() throws {
        let (m, signer) = try Fixture.signer(); defer { m.shutdown() }
        let xades = StepLog()
        _ = try XAdES.sign(files: [XAdESFile(name: "a.txt", data: Data("a".utf8))], packaging: .detached, signer: signer,
                           timestamp: Fixture.fakeTSA(signer: signer), validation: Fixture.collector(), progress: xades.report)
        XCTAssertEqual(xades.value, [.longTerm, .signing, .timestamp], "XAdES-C gathers revocation data before it signs")
        let cades = StepLog()
        _ = try CAdES.sign(Data("a".utf8), packaging: .detached, signer: signer, chain: [], progress: cades.report)
        XCTAssertEqual(cades.value, [.signing], "no timestamp asked for, none reported")
    }

    func testBatchReportsSavingForEveryFile() throws {
        let (m, signer) = try Fixture.signer(); defer { m.shutdown() }
        let fm = FileManager.default
        let dir = fm.temporaryDirectory.appendingPathComponent("semna-batch-\(UUID().uuidString)")
        try fm.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: dir) }
        let inputs = try (1...2).map { i -> URL in
            let u = dir.appendingPathComponent("doc\(i).pdf")
            try Fixture.simplePDF().write(to: u)
            return u
        }
        let log = StepLog()
        var o = PDFSignOptions(reason: "", location: "")
        o.progress = log.report
        let results = try PDFBatch.sign(inputs: inputs, folder: dir, signer: signer, chain: [], options: o)
        XCTAssertEqual(results.compactMap(\.output).count, 2)
        XCTAssertEqual(log.value, [.signing, .saving, .signing, .saving])
    }

    func testWebsiteStampLandsWhereTheUserPutIt() throws {
        let (m, signer) = try Fixture.signer(); defer { m.shutdown() }
        let request = BrowserSignRequest(origin: "https://msign.gov.md", data: Fixture.simplePDF(), contentType: "pdf", signFormat: "PAdES",
                                         signatureType: "", certificateDER: signer.certificate.der)
        let rect = CGRect(x: 50, y: 60, width: PDFSigner.stampSize.width, height: PDFSigner.stampSize.height)
        let content = StampContent(title: "Signed", signerName: "Ștefan Țurcanu", dateLine: "2026.11.28", detailLine: "", issuerLine: "Test CA")
        let log = StepLog()
        let stamped = try BrowserSigning.sign(request, signer: signer, chain: [Fixture.pki.ca], timestampServer: nil, reason: "Test",
                                              stamp: WebsiteStamp(pageIndex: 1, rect: rect, content: content), progress: log.report)
        XCTAssertEqual(log.value, [.signing])
        let page = try XCTUnwrap(PDFDocument(data: stamped)?.page(at: 1))
        let widget = try XCTUnwrap(page.annotations.first { $0.widgetFieldType == .signature })
        XCTAssertEqual(widget.bounds.origin.x, 50, accuracy: 0.5)
        XCTAssertEqual(widget.bounds.origin.y, 60, accuracy: 0.5)
        XCTAssertEqual(widget.bounds.width, rect.width, accuracy: 0.5)

        // Without a stamp the signature stays invisible, as before.
        let plain = try BrowserSigning.sign(request, signer: signer, chain: [], timestampServer: nil, reason: "Test")
        let field = try XCTUnwrap(PDFDocument(data: plain)?.page(at: 0)?.annotations.first { $0.widgetFieldType == .signature })
        XCTAssertEqual(field.bounds.width, 0)
    }
}

final class SavedPINStoreTests: XCTestCase {
    /// A separate keychain service, and no Touch ID: the authenticator is replaced.
    private func store() -> SavedPINStore {
        SavedPINStore(service: "app.semna.mac.pin.tests.\(UUID().uuidString)", authenticate: { _ in nil })
    }

    func testSaveListLoadDelete() async throws {
        let s = store()
        defer { s.deleteAll() }
        let key = SavedPINKey(serial: "0A1B2C", certificateSHA256: "ABCDEF")
        XCTAssertEqual(key.certificateSHA256, "abcdef")
        do {
            try s.save(Data("1234".utf8), for: key, name: "Ștefan Țurcanu", tokenLabel: "Mock Token")
        } catch SavedPINStore.Failure.keychain(let status) {
            throw XCTSkip("No keychain available to this test runner (\(status))")
        }
        XCTAssertTrue(s.contains(key))
        XCTAssertFalse(s.contains(SavedPINKey(serial: "0A1B2C", certificateSHA256: "000000")), "another certificate on the same token")
        let listed = s.list()
        XCTAssertEqual(listed.map(\.key), [key])
        XCTAssertEqual(listed.first?.name, "Ștefan Țurcanu")
        XCTAssertEqual(listed.first?.tokenLabel, "Mock Token")
        let pin = try await s.load(key, reason: "test")
        XCTAssertEqual(pin, Data("1234".utf8))

        try s.save(Data("5678".utf8), for: key, name: "Ștefan Țurcanu", tokenLabel: "Mock Token")
        XCTAssertEqual(s.list().count, 1, "saving again replaces")
        let replaced = try await s.load(key, reason: "test")
        XCTAssertEqual(replaced, Data("5678".utf8))

        s.delete(key)
        XCTAssertFalse(s.contains(key))
        do {
            _ = try await s.load(key, reason: "test")
            XCTFail("deleted")
        } catch SavedPINStore.Failure.notFound {}
    }

    func testDeletingByTokenAndCancelledAuthentication() async throws {
        let s = SavedPINStore(service: "app.semna.mac.pin.tests.\(UUID().uuidString)", authenticate: { _ in
            throw LAErrorBox.cancelled
        })
        defer { s.deleteAll() }
        let a = SavedPINKey(serial: "T1", certificateSHA256: "aa"), b = SavedPINKey(serial: "T1", certificateSHA256: "bb"), c = SavedPINKey(serial: "T2", certificateSHA256: "aa")
        do {
            for k in [a, b, c] { try s.save(Data("1234".utf8), for: k, name: "n", tokenLabel: "t") }
        } catch SavedPINStore.Failure.keychain(let status) {
            throw XCTSkip("No keychain available to this test runner (\(status))")
        }
        do {
            _ = try await s.load(a, reason: "test")
            XCTFail("authentication was refused, so no PIN")
        } catch SavedPINStore.Failure.cancelled {}
        s.delete(serial: "T1")
        XCTAssertEqual(s.list().map(\.key), [c])
    }
}

import LocalAuthentication
enum LAErrorBox {
    static var cancelled: LAError { LAError(.userCancel) }
}

final class SiteIconTests: XCTestCase {
    private func png(edge: Int) -> Data {
        let ctx = CGContext(data: nil, width: edge, height: edge, bitsPerComponent: 8, bytesPerRow: 0,
                            space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        ctx.setFillColor(CGColor(srgbRed: 0.1, green: 0.2, blue: 0.6, alpha: 1))
        ctx.fill(CGRect(x: 0, y: 0, width: edge, height: edge))
        let out = NSMutableData()
        let dest = CGImageDestinationCreateWithData(out, "public.png" as CFString, 1, nil)!
        CGImageDestinationAddImage(dest, ctx.makeImage()!, nil)
        CGImageDestinationFinalize(dest)
        return out as Data
    }

    func testLinksAreReadBestFirstAndSVGIsSkipped() {
        let html = Data("""
        <html><head>
        <link rel="stylesheet" href="/a.css">
        <link rel="icon" type="image/svg+xml" href="/icon.svg">
        <link rel="shortcut icon" href="/favicon-16.png" sizes="16x16">
        <LINK REL='icon' HREF='/favicon-32.png' sizes='32x32'>
        <link href="https://cdn.other.example/i.png" rel="icon" sizes="64x64">
        <link rel="apple-touch-icon" href="touch.png?v=1&amp;x=2">
        </head><body><link rel="icon" href="/late.png"></body></html>
        """.utf8)
        let base = URL(string: "https://msign.gov.md/")!
        let links = SiteIconFetcher.iconLinks(in: html, base: base).map(\.absoluteString)
        XCTAssertEqual(links.first, "https://msign.gov.md/touch.png?v=1&x=2")
        XCTAssertFalse(links.contains { $0.hasSuffix(".svg") })
        XCTAssertFalse(links.contains("https://msign.gov.md/late.png"), "only the head is read")
        XCTAssertEqual(Array(links.dropFirst()), ["https://cdn.other.example/i.png", "https://msign.gov.md/favicon-32.png", "https://msign.gov.md/favicon-16.png"])
        XCTAssertFalse(SiteIconFetcher.sameSite(URL(string: links[1])!, host: "msign.gov.md"), "another host is never asked")
        XCTAssertTrue(SiteIconFetcher.sameSite(URL(string: "https://static.msign.gov.md/i.png")!, host: "msign.gov.md"))
        XCTAssertFalse(SiteIconFetcher.sameSite(URL(string: "https://gov.md/i.png")!, host: "msign.gov.md"), "not the parent domain")
        XCTAssertTrue(SiteIconFetcher.sameSite(URL(string: "https://example.md/i.png")!, host: "www.example.md"))
        XCTAssertFalse(SiteIconFetcher.sameSite(URL(string: "http://msign.gov.md/i.png")!, host: "msign.gov.md"))
    }

    func testOnlyBitmapsAreDecodedAndShrunk() throws {
        let small = try XCTUnwrap(SiteIconFetcher.normalize(png(edge: 180)))
        let source = try XCTUnwrap(CGImageSourceCreateWithData(small as CFData, nil))
        let props = try XCTUnwrap(CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any])
        XCTAssertEqual(props[kCGImagePropertyPixelWidth] as? Int, SiteIconFetcher.pixelSize)
        XCTAssertNil(SiteIconFetcher.normalize(Data(#"<svg xmlns="http://www.w3.org/2000/svg"><script>alert(1)</script></svg>"#.utf8)))
        XCTAssertNil(SiteIconFetcher.normalize(Data("<!doctype html><title>404</title>".utf8)))
        XCTAssertNil(SiteIconFetcher.normalize(Data(repeating: 0x89, count: 100)))
        XCTAssertNil(SiteIconFetcher.normalize(png(edge: 2048)), "absurd sizes are refused before decoding")
        XCTAssertNil(SiteIconFetcher.normalize(Data(count: SiteIconFetcher.maxIconBytes + 1)))
    }

    func testFetchUsesTheSiteOnlyAndFallsBackToFaviconICO() throws {
        let icon = png(edge: 32)
        var asked: [String] = []
        let page = Data(#"<head><link rel="icon" href="https://tracker.example/x.png"><link rel="icon" href="/broken.png"></head>"#.utf8)
        let result = try SiteIconFetcher.fetch(origin: "https://msign.gov.md") { url, limit in
            asked.append(url.absoluteString)
            switch url.path {
            case "/": XCTAssertEqual(limit, SiteIconFetcher.maxPageBytes); return (200, page)
            case "/broken.png": return (404, Data())
            case "/favicon.ico": XCTAssertEqual(limit, SiteIconFetcher.maxIconBytes); return (200, icon)
            default: return (404, Data())
            }
        }
        XCTAssertNotNil(SiteIconFetcher.normalize(result))
        XCTAssertEqual(asked, ["https://msign.gov.md/", "https://msign.gov.md/broken.png", "https://msign.gov.md/favicon.ico"])
        XCTAssertThrowsError(try SiteIconFetcher.fetch(origin: "http://msign.gov.md") { _, _ in (200, icon) })
    }

    func testCacheRefreshesMonthlyAndRemembersFailures() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("semna-icons-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: folder) }
        var works = true, calls = 0
        let icon = png(edge: 32)
        let cache = SiteIconCache(folder: folder) { _ in
            calls += 1
            if works { return icon }
            throw SiteIconFetcher.Failure.noIcon
        }
        let site = "https://msign.gov.md"
        XCTAssertTrue(cache.needsRefresh(site))
        XCTAssertNotNil(cache.refresh(site))
        XCTAssertEqual(cache.icon(for: site), icon)
        XCTAssertFalse(cache.needsRefresh(site))
        XCTAssertTrue(cache.needsRefresh(site, now: Date().addingTimeInterval(31 * 86400)))
        works = false
        XCTAssertNil(cache.refresh(site))
        XCTAssertEqual(cache.icon(for: site), icon, "a failed refresh keeps the old icon")
        XCTAssertFalse(cache.needsRefresh(site), "and does not ask again right away")
        let other = "https://example.md"
        XCTAssertNil(cache.refresh(other))
        XCTAssertFalse(cache.needsRefresh(other), "a site without an icon is not asked again within a day")
        XCTAssertTrue(cache.needsRefresh(other, now: Date().addingTimeInterval(2 * 86400)))
        cache.remove(site)
        XCTAssertNil(cache.icon(for: site))
        XCTAssertEqual(calls, 3)
    }
}

final class PasswordPaddingTests: XCTestCase {
    func testStrictPKCS7() {
        let block = Data(repeating: 0xAA, count: 12) + Data(repeating: 4, count: 4)
        XCTAssertEqual(AES.removePKCS7(block), Data(repeating: 0xAA, count: 12))
        XCTAssertEqual(AES.removePKCS7(Data(repeating: 16, count: 16)), Data())
        XCTAssertNil(AES.removePKCS7(Data(repeating: 0xAA, count: 13) + Data([1, 2, 3])), "padding bytes must all match")
        XCTAssertNil(AES.removePKCS7(Data(repeating: 0, count: 16)), "zero is not a padding length")
        XCTAssertNil(AES.removePKCS7(Data(repeating: 17, count: 32)), "longer than a block")
        XCTAssertNil(AES.removePKCS7(Data(repeating: 1, count: 15)), "not whole blocks")
        XCTAssertNil(AES.removePKCS7(Data()))
    }

    /// Without an authentication tag only the padding can reveal a wrong key, and it does so except about once in
    /// 256 tries (a final byte of 0x01). Before the strict check, most wrong keys "succeeded".
    func testWrongKeysAreAlmostAlwaysRefused() throws {
        let key = Data((0..<32).map { _ in UInt8.random(in: 0...255) }), iv = Data(repeating: 7, count: 16)
        let plain = Data("Contract confidențial, 2026".utf8)
        let cipher = try XCTUnwrap(AES.cbc(encrypt: true, key: key, iv: iv, input: plain))
        XCTAssertEqual(AES.cbc(encrypt: false, key: key, iv: iv, input: cipher), plain)
        let tries = 5000
        var accepted = 0
        for _ in 0..<tries {
            let wrong = Data((0..<32).map { _ in UInt8.random(in: 0...255) })
            if AES.cbc(encrypt: false, key: wrong, iv: iv, input: cipher) != nil { accepted += 1 }
        }
        XCTAssertLessThan(Double(accepted) / Double(tries), 0.015, "\(accepted) of \(tries) wrong keys passed the padding check")
        XCTAssertNil(AES.cbc(encrypt: false, key: key, iv: iv, input: cipher.dropLast()), "not whole blocks")
    }

    func testWrongPasswordsOnAMoldSignFileFail() throws {
        let plain = Data("Document semnat de Ștefan Țurcanu".utf8)
        let file = try PasswordCrypto.encrypt(plain, password: "parolă corectă", keyBits: 256)
        XCTAssertEqual(try PasswordCrypto.decrypt(file, password: "parolă corectă"), plain)
        let tries = 48
        var accepted = 0
        for i in 0..<tries {
            do {
                let out = try PasswordCrypto.decrypt(file, password: "greșită-\(i)-\(UUID().uuidString.prefix(6))")
                XCTAssertNotEqual(out, plain)
                accepted += 1
            } catch SemnaError.wrongPassword {}
        }
        // Expected about 0.2 of 48. Three or more would mean the padding check is not doing its job.
        XCTAssertLessThan(accepted, 3, "\(accepted) of \(tries) wrong passwords were accepted")
    }
}
