import Foundation
import XCTest
@testable import SemnaCLIKit
import SemnaCore

final class ArgumentTests: XCTestCase {
    let sign = SemnaCLI.specs["sign"]!

    func testFlagsOptionsAndPositionals() throws {
        let a = try ArgumentParser.parse(["in.pdf", "--format", "xades", "--no-timestamp", "--reason=Acord", "out.xml", "--json"], spec: sign)
        XCTAssertEqual(a.positionals, ["in.pdf", "out.xml"])
        XCTAssertEqual(a.value("format"), "xades")
        XCTAssertEqual(a.value("reason"), "Acord")
        XCTAssertTrue(a.has("no-timestamp"))
        XCTAssertTrue(a.json)
        XCTAssertFalse(a.has("ltv"))
    }

    func testValuesMayContainEqualsAndStartWithDashAfterDoubleDash() throws {
        let a = try ArgumentParser.parse(["--reason=a=b", "--", "-odd-name.pdf"], spec: sign)
        XCTAssertEqual(a.value("reason"), "a=b")
        XCTAssertEqual(a.positionals, ["-odd-name.pdf"])
    }

    func testRepeatableOptions() throws {
        let a = try ArgumentParser.parse(["f", "--driver", "/a.dylib", "--driver=/b.dylib"], spec: sign)
        XCTAssertEqual(a.values("driver"), ["/a.dylib", "/b.dylib"])
        XCTAssertThrowsError(try ArgumentParser.parse(["f", "--format", "xades", "--format", "cades"], spec: sign))
    }

    func testUnknownOptionsAndShortFormsAreRefused() {
        for args in [["f", "--frobnicate"], ["f", "-f"], ["f", "--json=yes"], ["f", "--format"]] {
            XCTAssertThrowsError(try ArgumentParser.parse(args, spec: sign), "\(args)") { e in
                XCTAssertEqual((e as? CLIError)?.code, .usage)
            }
        }
    }

    func testPositionalCounts() {
        XCTAssertThrowsError(try ArgumentParser.parse([], spec: sign))
        XCTAssertThrowsError(try ArgumentParser.parse(["a", "b", "c"], spec: sign))
        XCTAssertThrowsError(try ArgumentParser.parse(["a"], spec: SemnaCLI.specs["encrypt"]!))
        XCTAssertNoThrow(try ArgumentParser.parse(["--help"], spec: sign), "help needs no files")
    }

    func testSecretsAreNeverAcceptedAsArguments() {
        for args in [["f", "--pin", "1234"], ["f", "--pin=1234"], ["f", "--password", "x"], ["f", "--puk=1"], ["f", "--secret", "x"]] {
            XCTAssertThrowsError(try ArgumentParser.parse(args, spec: sign), "\(args)") { e in
                XCTAssertTrue((e as? CLIError)?.message.contains("never accepted") == true)
            }
        }
        // The stdin flags are allowed, and carry no value.
        XCTAssertNoThrow(try ArgumentParser.parse(["f", "--pin-stdin"], spec: sign))
        XCTAssertThrowsError(try ArgumentParser.parse(["f", "--pin-stdin=1234"], spec: sign))
    }

    func testEveryCommandSpecAcceptsJSONAndHelp() {
        for (name, spec) in SemnaCLI.specs {
            XCTAssertTrue(spec.flags.contains("json"), name)
            XCTAssertTrue(spec.flags.contains("help"), name)
        }
    }

    func testRunReportsUsageErrorsWithExitCodeOne() {
        var err = ""
        let console = Console(out: { _ in }, err: { err += $0 })
        XCTAssertEqual(SemnaCLI.run(["frobnicate"], console: console), 1)
        XCTAssertEqual(SemnaCLI.run(["sign", "x", "--pin", "1"], console: console), 1)
        XCTAssertTrue(err.contains("never accepted"))
    }

    func testJSONErrorsCarryTheExitCode() {
        var out = ""
        let console = Console(out: { out += $0 }, err: { _ in })
        let code = SemnaCLI.run(["verify", "/nonexistent/file.pdf", "--json"], console: console)
        XCTAssertEqual(code, 1)
        let json = JSON.parse(out) as? [String: Any]
        XCTAssertEqual(json?["ok"] as? Bool, false)
        XCTAssertEqual((json?["error"] as? [String: Any])?["code"] as? Int, 1)
    }

    func testVersionAndCapabilities() {
        var out = ""
        let console = Console(out: { out += $0 + "\n" }, err: { _ in })
        XCTAssertEqual(SemnaCLI.run(["--version"], console: console), 0)
        XCTAssertEqual(out, "semna \(SemnaVersion.string)\n")
        out = ""
        XCTAssertEqual(SemnaCLI.run(["capabilities", "--json"], console: console), 0)
        let json = JSON.parse(out) as? [String: Any]
        XCTAssertEqual((json?["exit_codes"] as? [String: String])?.count, ExitCode.allCases.count)
        XCTAssertEqual((json?["sign"] as? [String: Any])?["formats"] as? [String], ["pades", "xades", "cades"])
    }

    func testAppVersionMatchesTheBundle() throws {
        let plist = try Data(contentsOf: CLIFixture.repo.appendingPathComponent("Resources/Info.plist"))
        let dict = try PropertyListSerialization.propertyList(from: plist, format: nil) as? [String: Any]
        XCTAssertEqual(dict?["CFBundleShortVersionString"] as? String, SemnaVersion.string, "keep SemnaVersion in step with Info.plist")
        XCTAssertEqual(dict?["CFBundleIdentifier"] as? String, AppSettings.bundleIdentifier)
    }

    func testErrorMapping() {
        XCTAssertEqual(CLIError.from(SemnaError.wrongPIN(attemptsLeft: .unknown)).code, .wrongPIN)
        XCTAssertEqual(CLIError.from(SemnaError.wrongPassword).code, .wrongPIN)
        XCTAssertEqual(CLIError.from(SemnaError.pinLocked).code, .pinLocked)
        XCTAssertEqual(CLIError.from(SemnaError.tokenRemoved).code, .noToken)
        XCTAssertEqual(CLIError.from(SemnaError.timestampFailed("x")).code, .network)
        XCTAssertEqual(CLIError.from(SemnaError.revocationUnavailable).code, .network)
        XCTAssertEqual(CLIError.from(SemnaError.certificateRevoked("x")).code, .certificate)
        XCTAssertEqual(CLIError.from(SemnaError.pdfMalformed("x")).code, .usage)
    }

    func testDefaultOutputNamesFollowTheApp() {
        XCTAssertEqual(Signing.defaultOutputName(for: "Contract.pdf", format: .pades, enveloping: false), "Contract-signed.pdf")
        XCTAssertEqual(Signing.defaultOutputName(for: "a.docx", format: .cades, enveloping: false), "a.docx.p7s")
        XCTAssertEqual(Signing.defaultOutputName(for: "a.docx", format: .cades, enveloping: true), "a.docx.p7m")
        XCTAssertEqual(Signing.defaultOutputName(for: "a.docx", format: .xades, enveloping: false), "a-signature.xml")
    }

    func testNextFreeNameNeverReusesAFile() throws {
        let dir = CLIFixture.folder()
        XCTAssertEqual(Files.nextFree("a-signed.pdf", in: dir).lastPathComponent, "a-signed.pdf")
        try Data().write(to: dir.appendingPathComponent("a-signed.pdf"))
        try Data().write(to: dir.appendingPathComponent("a-signed-2.pdf"))
        XCTAssertEqual(Files.nextFree("a-signed.pdf", in: dir).lastPathComponent, "a-signed-3.pdf")
    }

    func testWriteNewRefusesExistingFilesAndLinks() throws {
        let dir = CLIFixture.folder()
        let target = dir.appendingPathComponent("out.bin")
        try Files.writeNew(Data("one".utf8), to: target)
        XCTAssertThrowsError(try Files.writeNew(Data("two".utf8), to: target))
        XCTAssertEqual(try Data(contentsOf: target), Data("one".utf8))
        let link = dir.appendingPathComponent("link.bin")
        try FileManager.default.createSymbolicLink(at: link, withDestinationURL: dir.appendingPathComponent("elsewhere"))
        XCTAssertThrowsError(try Files.writeNew(Data("x".utf8), to: link), "a dangling link is still an existing name")
        XCTAssertFalse(FileManager.default.fileExists(atPath: dir.appendingPathComponent("elsewhere").path))
        let leftovers = try FileManager.default.contentsOfDirectory(atPath: dir.path).filter { $0.hasSuffix(".tmp") }
        XCTAssertEqual(leftovers, [])
    }

    func testSignRequestValidation() throws {
        let pdf = CLIFixture.pdf()
        var r = SignRequest(inputName: "a.pdf", inputData: pdf, format: .pades)
        XCTAssertNoThrow(try Signing.validate(r))
        r.longTerm = true
        XCTAssertThrowsError(try Signing.validate(r), "LTV needs a timestamp")
        r.timestampServer = "http://tsa.example/"
        XCTAssertNoThrow(try Signing.validate(r))
        r.enveloping = true
        XCTAssertThrowsError(try Signing.validate(r))
        r.enveloping = false
        r.stamp = true; r.page = 5
        XCTAssertThrowsError(try Signing.validate(r)) { e in XCTAssertTrue((e as? CLIError)?.message.contains("no page 6") == true) }
        var x = SignRequest(inputName: "a.txt", inputData: Data("hi".utf8), format: .pades)
        XCTAssertThrowsError(try Signing.validate(x), "not a PDF")
        x.format = .xades
        x.completeReferences = true
        XCTAssertThrowsError(try Signing.validate(x), "XAdES-C needs a timestamp")
        x.timestampServer = "ftp://nope"
        XCTAssertThrowsError(try Signing.validate(x))
    }
}
