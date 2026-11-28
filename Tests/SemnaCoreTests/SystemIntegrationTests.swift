import Foundation
import XCTest
@testable import SemnaCore

final class AppLinkTests: XCTestCase {
    private var folder: URL!
    private var pdf: URL!
    private var other: URL!

    override func setUpWithError() throws {
        folder = FileManager.default.temporaryDirectory.appendingPathComponent("semna-links-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        pdf = folder.appendingPathComponent("contract semnat+final ș.pdf")
        other = folder.appendingPathComponent("anexa.xml")
        try Data("%PDF-1.7\n".utf8).write(to: pdf)
        try Data("<a/>".utf8).write(to: other)
    }

    override func tearDownWithError() throws { try? FileManager.default.removeItem(at: folder) }

    private func link(_ s: String) -> URL { URL(string: s)! }
    private func encoded(_ path: String) -> String { path.addingPercentEncoding(withAllowedCharacters: .alphanumerics.union(CharacterSet(charactersIn: "/._-")))! }

    func testSignLinkWithSeveralFiles() throws {
        let parsed = try AppLink.parse(link("semna://sign?file=\(encoded(pdf.path))&file=\(encoded(other.path))&file=\(encoded(pdf.path))"))
        XCTAssertEqual(parsed, .sign([pdf.standardizedFileURL, other.standardizedFileURL]), "duplicates are dropped, order is kept")
    }

    func testVerifyLinkAcceptsFileURLAndPathForm() throws {
        XCTAssertEqual(try AppLink.parse(link("semna://verify?file=\(encoded(pdf.absoluteString))")), .verify(pdf.standardizedFileURL))
        XCTAssertEqual(try AppLink.parse(link("SEMNA:verify?file=\(encoded(pdf.path))")), .verify(pdf.standardizedFileURL))
        XCTAssertEqual(try AppLink.parse(link("semna://history")), .history)
    }

    func testRoundTrip() throws {
        for value in [AppLink.sign([pdf, other]), .verify(pdf), .history] {
            XCTAssertEqual(try AppLink.parse(value.url), value, value.url.absoluteString)
        }
    }

    func testDotsAreResolved() throws {
        let twisted = folder.path + "/../" + folder.lastPathComponent + "/./anexa.xml"
        XCTAssertEqual(try AppLink.parse(link("semna://verify?file=\(encoded(twisted))")), .verify(other.standardizedFileURL))
    }

    func testRefusesAnythingButExistingLocalFiles() {
        let refused = [
            "semna://sign",                                          // no file
            "semna://sign?file=",                                    // empty
            "semna://sign?file=relative/path.pdf",                   // not absolute
            "semna://sign?file=~/Documents/a.pdf",                   // not expanded
            "semna://sign?file=https://example.com/a.pdf",           // remote
            "semna://sign?file=file://server/share/a.pdf",           // file URL with a host
            "semna://sign?file=smb://server/a.pdf",
            "semna://verify?file=\(encoded(folder.path))",           // a folder
            "semna://verify?file=/dev/zero",                         // a device
            "semna://verify?file=\(encoded(folder.path))/missing.pdf",
            "semna://verify?file=\(encoded(pdf.path))&file=\(encoded(other.path))", // verify takes one file
            "semna://sign?file=\(encoded(pdf.path))%00.txt",         // embedded NUL
            "semna://delete?file=\(encoded(pdf.path))",              // unknown action
            "https://semna.md/sign?file=\(encoded(pdf.path))",       // not our scheme
        ]
        for s in refused {
            XCTAssertThrowsError(try AppLink.parse(link(s)), s)
        }
    }

    func testRefusesHugeBatches() {
        let query = Array(repeating: "file=\(encoded(pdf.path))", count: AppLink.maxFiles + 1).joined(separator: "&")
        XCTAssertThrowsError(try AppLink.parse(link("semna://sign?\(query)"))) { XCTAssertEqual($0 as? AppLink.Problem, .tooManyFiles) }
    }

    func testUnreadableFileIsRefused() throws {
        try FileManager.default.setAttributes([.posixPermissions: 0o000], ofItemAtPath: other.path)
        defer { try? FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: other.path) }
        XCTAssertThrowsError(try AppLink.parse(link("semna://verify?file=\(encoded(other.path))")))
    }
}

final class SpotlightEntryTests: XCTestCase {
    func testOnlyNameDateAndFormatOfLocalSignatures() throws {
        let (m, signer) = try Fixture.signer(); defer { m.shutdown() }
        let date = Date(timeIntervalSince1970: 1_800_000_000)
        let local = SignatureRecord(date: date, documentName: "contract.pdf", output: URL(fileURLWithPath: "/Users/x/contract-semnat.pdf"), outputData: Data("x".utf8), format: "PAdES-LT", algorithm: "RSA-SHA256", timestamped: true, certificate: signer.certificate)
        let web = SignatureRecord(documentName: "login", output: nil, outputData: Data(), format: "XAdES-T", algorithm: "RSA-SHA256", timestamped: true, certificate: signer.certificate, origin: "https://msign.gov.md")
        let entries = SpotlightEntry.entries(from: [local, web])
        XCTAssertEqual(entries, [SpotlightEntry(id: local.id, fileName: "contract.pdf", date: date, format: "PAdES-LT")])
        // The type itself has room for nothing else.
        XCTAssertEqual(Mirror(reflecting: entries[0]).children.compactMap(\.label), ["id", "fileName", "date", "format"])
    }
}

final class DocumentVerifierTests: XCTestCase {
    func testFindsDetachedContentBesideTheSignature() throws {
        let (m, signer) = try Fixture.signer(); defer { m.shutdown() }
        let folder = Fixture.work.appendingPathComponent("verifier-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let payload = Data("conținut\n".utf8)
        try payload.write(to: folder.appendingPathComponent("act.txt"))

        let xades = folder.appendingPathComponent("act.xml")
        try XAdES.sign(files: [XAdESFile(name: "act.txt", data: payload)], packaging: .detached, signer: signer).write(to: xades)
        let x = try DocumentVerifier.verify(file: xades, trust: Fixture.store, checkRevocation: false)
        XCTAssertEqual(x.reports.map(\.isValid), [true])
        XCTAssertFalse(x.carriesContent)

        let p7s = folder.appendingPathComponent("act.txt.p7s")
        try CAdES.sign(payload, packaging: .detached, signer: signer, chain: []).write(to: p7s)
        let c = try DocumentVerifier.verify(file: p7s, trust: Fixture.store, checkRevocation: false)
        XCTAssertEqual(c.reports.map(\.isValid), [true])
        XCTAssertFalse(c.carriesContent)

        // The same signature beside a changed file must fail.
        try Data("altceva".utf8).write(to: folder.appendingPathComponent("act.txt"))
        XCTAssertEqual(try DocumentVerifier.verify(file: p7s, trust: Fixture.store, checkRevocation: false).reports.map(\.integrity), [.altered])
    }

    func testUnsignedFileThrowsOrReportsNothing() throws {
        let file = Fixture.work.appendingPathComponent("plain-\(UUID().uuidString).txt")
        try Data("nothing signed here".utf8).write(to: file)
        defer { try? FileManager.default.removeItem(at: file) }
        if let outcome = try? DocumentVerifier.verify(file: file, trust: Fixture.store, checkRevocation: false) {
            XCTAssertTrue(outcome.reports.isEmpty)
        }
    }
}
