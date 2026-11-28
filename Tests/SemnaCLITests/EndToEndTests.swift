import Foundation
import XCTest
@testable import SemnaCLIKit
import SemnaCore

/// The built semna-cli against the mock token, as a user or script would run it.
final class EndToEndTests: XCTestCase {
    var dir: URL!
    let anchor = ["--trust-anchor", CLIFixture.pki.ca.path]

    override func setUpWithError() throws {
        dir = CLIFixture.folder()
        try CLIFixture.pdf(pages: 2).write(to: dir.appendingPathComponent("contract.pdf"))
        try Data("Acord de colaborare\n".utf8).write(to: dir.appendingPathComponent("acord.txt"))
    }

    func path(_ name: String) -> String { dir.appendingPathComponent(name).path }

    func signArgs(_ input: String, _ extra: [String] = []) -> [String] {
        ["sign", path(input), "--no-timestamp", "--pin-stdin", "--json"] + CLIFixture.tokenArgs + extra
    }

    func testListingCommands() throws {
        let drivers = try CLIFixture.run(["drivers", "--json"] + CLIFixture.tokenArgs)
        XCTAssertEqual(drivers.status, 0, drivers.stderr)
        XCTAssertEqual(drivers.json["any_ready"] as? Bool, true)
        let tokens = try CLIFixture.run(["tokens", "--json"] + CLIFixture.tokenArgs)
        XCTAssertEqual(((tokens.json["tokens"] as? [[String: Any]])?.first)?["label"] as? String, "Mock Token")
        let certs = try CLIFixture.run(["certs", "--json"] + CLIFixture.tokenArgs)
        XCTAssertEqual(((certs.json["certificates"] as? [[String: Any]])?.first)?["sha256"] as? String, CLIFixture.leafSHA)
        let none = try CLIFixture.run(["tokens", "--no-app-settings", "--driver", "/usr/lib/libSystem.B.dylib"])
        XCTAssertEqual(none.status, ExitCode.noToken.rawValue)
    }

    func testExportCertificate() throws {
        let r = try CLIFixture.run(["export-cert", "--cert", String(CLIFixture.leafSHA.prefix(12)), "--out", path("me.cer")] + CLIFixture.tokenArgs)
        XCTAssertEqual(r.status, 0, r.stderr)
        XCTAssertEqual(try Data(contentsOf: dir.appendingPathComponent("me.cer")), CLIFixture.pki.leaf.der)
        let again = try CLIFixture.run(["export-cert", "--cert", CLIFixture.leafSHA, "--out", path("me.cer")] + CLIFixture.tokenArgs)
        XCTAssertEqual(again.status, 1, "never overwrites")
    }

    func testSignAndVerifyEveryFormat() throws {
        let cases: [(String, [String], String, String)] = [
            ("contract.pdf", [], "contract-signed.pdf", "PAdES-B"),
            ("contract.pdf", ["--stamp", "--page", "2", "--reason", "Aprobat", "--location", "Chișinău"], "contract-signed-2.pdf", "PAdES-B"),
            ("acord.txt", [], "acord-signature.xml", "XAdES-BES"),
            ("acord.txt", ["--format", "xades", "--enveloping"], "acord-signature-2.xml", "XAdES-BES"),
            ("acord.txt", ["--format", "cades"], "acord.txt.p7s", "CAdES-BES"),
            ("acord.txt", ["--format", "cades", "--enveloping"], "acord.txt.p7m", "CAdES-BES"),
            ("contract.pdf", ["--format", "cades"], "contract.pdf.p7s", "CAdES-BES"),
        ]
        for (input, extra, output, format) in cases {
            let s = try CLIFixture.run(signArgs(input, extra), stdin: "1234\n")
            XCTAssertEqual(s.status, 0, "\(extra): \(s.stderr)")
            XCTAssertEqual(s.json["output"] as? String, path(output))
            XCTAssertEqual(s.json["format"] as? String, format)
            let v = try CLIFixture.run(["verify", path(output), "--json"] + anchor)
            XCTAssertEqual(v.status, 0, "\(output): \(v.stdout)")
            XCTAssertEqual(v.json["verdict"] as? String, "valid")
            XCTAssertEqual(v.json["valid"] as? Bool, true)
            XCTAssertEqual(v.json["signature_count"] as? Int, 1)
        }
        // Without the test root the same signature is intact but untrusted.
        let untrusted = try CLIFixture.run(["verify", path("contract-signed.pdf"), "--json"])
        XCTAssertEqual(untrusted.status, ExitCode.invalid.rawValue)
        XCTAssertEqual(untrusted.json["verdict"] as? String, "untrusted")
        XCTAssertEqual(untrusted.json["ok"] as? Bool, true, "ok means the check ran, not that it passed")
    }

    func testTamperingAndMissingOriginals() throws {
        XCTAssertEqual(try CLIFixture.run(signArgs("acord.txt"), stdin: "1234\n").status, 0)
        XCTAssertEqual(try CLIFixture.run(signArgs("acord.txt", ["--format", "cades"]), stdin: "1234\n").status, 0)
        XCTAssertEqual(try CLIFixture.run(signArgs("contract.pdf"), stdin: "1234\n").status, 0)

        // Move the original away: incomplete, then complete again with --original.
        let moved = dir.appendingPathComponent("kept")
        try FileManager.default.createDirectory(at: moved, withIntermediateDirectories: true)
        try FileManager.default.moveItem(at: dir.appendingPathComponent("acord.txt"), to: moved.appendingPathComponent("acord.txt"))
        for sig in ["acord-signature.xml", "acord.txt.p7s"] {
            let missing = try CLIFixture.run(["verify", path(sig), "--json"] + anchor)
            XCTAssertEqual(missing.status, 2)
            XCTAssertEqual(missing.json["verdict"] as? String, "incomplete", sig)
            let byDir = try CLIFixture.run(["verify", path(sig), "--original", moved.path, "--json"] + anchor)
            XCTAssertEqual(byDir.json["verdict"] as? String, "valid", sig)
            let byFile = try CLIFixture.run(["verify", path(sig), "--original", moved.appendingPathComponent("acord.txt").path, "--json"] + anchor)
            XCTAssertEqual(byFile.json["verdict"] as? String, "valid", sig)
        }
        // A changed original makes the signature invalid.
        try Data("Acord modificat\n".utf8).write(to: dir.appendingPathComponent("acord.txt"))
        let changed = try CLIFixture.run(["verify", path("acord-signature.xml"), "--json"] + anchor)
        XCTAssertEqual(changed.json["verdict"] as? String, "invalid")
        XCTAssertEqual(changed.status, 2)

        // Flip a byte inside the signed range of the PDF.
        var pdf = try Data(contentsOf: dir.appendingPathComponent("contract-signed.pdf"))
        let i = pdf.startIndex + 200
        pdf[i] = pdf[i] == 0x41 ? 0x42 : 0x41
        try pdf.write(to: dir.appendingPathComponent("tampered.pdf"))
        let tampered = try CLIFixture.run(["verify", path("tampered.pdf"), "--json"] + anchor)
        XCTAssertNotEqual(tampered.json["verdict"] as? String, "valid")
        XCTAssertEqual(tampered.status, 2)

        let unsigned = try CLIFixture.run(["verify", path("contract.pdf"), "--json"])
        XCTAssertEqual(unsigned.json["verdict"] as? String, "none")
        XCTAssertEqual(unsigned.status, 2)
    }

    func testWrongPINStopsAtOnceAndWritesNothing() throws {
        let r = try CLIFixture.run(signArgs("contract.pdf"), stdin: "0000\n")
        XCTAssertEqual(r.status, ExitCode.wrongPIN.rawValue, r.stderr)
        XCTAssertEqual((r.json["error"] as? [String: Any])?["kind"] as? String, "wrong_pin")
        XCTAssertFalse(FileManager.default.fileExists(atPath: path("contract-signed.pdf")))
        XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: dir.path).sorted(), ["acord.txt", "contract.pdf"])
    }

    func testPINIsNeverTakenFromArgumentsOrEnvironment() throws {
        let arg = try CLIFixture.run(signArgs("contract.pdf", ["--pin", "1234"]))
        XCTAssertEqual(arg.status, 1)
        // No terminal and no --pin-stdin: refused, even though stdin holds something.
        var args = signArgs("contract.pdf")
        args.removeAll { $0 == "--pin-stdin" }
        let noTTY = try CLIFixture.run(args, stdin: "1234\n")
        XCTAssertEqual(noTTY.status, 1)
        XCTAssertFalse(FileManager.default.fileExists(atPath: path("contract-signed.pdf")))
    }

    func testNeverOverwrites() throws {
        let target = path("out.xml")
        try Data("keep".utf8).write(to: URL(fileURLWithPath: target))
        let r = try CLIFixture.run(signArgs("acord.txt") + [target], stdin: "1234\n")
        XCTAssertEqual(r.status, 1)
        XCTAssertEqual(try Data(contentsOf: URL(fileURLWithPath: target)), Data("keep".utf8))
        let same = try CLIFixture.run(signArgs("acord.txt") + [path("acord.txt")], stdin: "1234\n")
        XCTAssertEqual(same.status, 1)
    }

    func testTimestampFailureIsANetworkErrorAndWritesNothing() throws {
        var args = signArgs("contract.pdf")
        args.removeAll { $0 == "--no-timestamp" }
        let r = try CLIFixture.run(args + ["--tsa", "http://127.0.0.1:9/"], stdin: "1234\n")
        XCTAssertEqual(r.status, ExitCode.network.rawValue, r.stderr)
        XCTAssertFalse(FileManager.default.fileExists(atPath: path("contract-signed.pdf")))
    }

    func testUnknownCertificateAndNoToken() throws {
        let unknown = try CLIFixture.run(signArgs("contract.pdf", ["--cert", "ffffffffffff"]), stdin: "1234\n")
        XCTAssertEqual(unknown.status, ExitCode.noToken.rawValue)
        let none = try CLIFixture.run(["sign", path("contract.pdf"), "--no-timestamp", "--pin-stdin", "--no-app-settings", "--driver", "/usr/lib/libSystem.B.dylib"], stdin: "1234\n")
        XCTAssertEqual(none.status, ExitCode.noToken.rawValue)
    }

    func testEncryptDecrypt() throws {
        XCTAssertEqual(try CLIFixture.run(["export-cert", "--cert", CLIFixture.leafSHA, "--out", path("me.pem"), "--pem"] + CLIFixture.tokenArgs).status, 0)
        let enc = try CLIFixture.run(["encrypt", path("acord.txt"), path("acord.txt.p7m"), "--cert", path("me.pem")])
        XCTAssertEqual(enc.status, 0, enc.stderr)
        let dec = try CLIFixture.run(["decrypt", path("acord.txt.p7m"), path("back.txt"), "--pin-stdin"] + CLIFixture.tokenArgs, stdin: "1234\n")
        XCTAssertEqual(dec.status, 0, dec.stderr)
        XCTAssertEqual(try Data(contentsOf: dir.appendingPathComponent("back.txt")), try Data(contentsOf: dir.appendingPathComponent("acord.txt")))
        let attrs = try FileManager.default.attributesOfItem(atPath: path("back.txt"))
        XCTAssertEqual((attrs[.posixPermissions] as? NSNumber)?.intValue, 0o600, "decrypted files are private")

        XCTAssertEqual(try CLIFixture.run(["encrypt", path("acord.txt"), path("acord.sym"), "--password-stdin"], stdin: "parolă\n").status, 0)
        let ok = try CLIFixture.run(["decrypt", path("acord.sym"), path("back2.txt"), "--password-stdin"], stdin: "parolă\n")
        XCTAssertEqual(ok.status, 0, ok.stderr)
        XCTAssertEqual(try Data(contentsOf: dir.appendingPathComponent("back2.txt")), try Data(contentsOf: dir.appendingPathComponent("acord.txt")))
        // Wrong passwords: never the plaintext, and almost always exit 3 (the format has no authentication tag).
        var wrong = 0
        for n in 0..<8 {
            let r = try CLIFixture.run(["decrypt", path("acord.sym"), path("bad\(n).txt"), "--password-stdin"], stdin: "gresit\(n)\n")
            if r.status == ExitCode.wrongPIN.rawValue { wrong += 1 }
            if let d = try? Data(contentsOf: dir.appendingPathComponent("bad\(n).txt")) {
                XCTAssertNotEqual(d, try Data(contentsOf: dir.appendingPathComponent("acord.txt")))
            }
        }
        XCTAssertGreaterThanOrEqual(wrong, 5)
    }
}

/// The MCP server as a client runs it: a child process spoken to over pipes.
final class MCPPipeTests: XCTestCase {
    func testHandshakeListAndVerifyOverPipes() throws {
        let dir = CLIFixture.folder()
        try CLIFixture.pdf().write(to: dir.appendingPathComponent("doc.pdf"))
        let signed = try CLIFixture.run(["sign", dir.appendingPathComponent("doc.pdf").path, "--no-timestamp", "--pin-stdin"] + CLIFixture.tokenArgs, stdin: "1234\n")
        XCTAssertEqual(signed.status, 0, signed.stderr)

        let meta = #""_meta":{"io.modelcontextprotocol/protocolVersion":"2026-07-28","io.modelcontextprotocol/clientCapabilities":{}}"#
        let lines = [
            #"{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-11-25","capabilities":{},"clientInfo":{"name":"test","version":"1"}}}"#,
            #"{"jsonrpc":"2.0","method":"notifications/initialized"}"#,
            #"{"jsonrpc":"2.0","id":2,"method":"tools/list"}"#,
            #"{"jsonrpc":"2.0","id":3,"method":"tools/call","params":{"name":"verify_document","arguments":{"root":"work","path":"doc-signed.pdf"}}}"#,
            #"{"jsonrpc":"2.0","id":4,"method":"tools/call","params":{"name":"verify_document","arguments":{"root":"work","path":"../../etc/passwd"}}}"#,
            #"{"jsonrpc":"2.0","id":5,"method":"server/discover","params":{\#(meta)}}"#,
            #"{"jsonrpc":"2.0","id":6,"method":"tools/call","params":{"name":"list_certificates","arguments":{},\#(meta)}}"#,
        ]
        let r = try CLIFixture.run(["mcp", "--root", "work=\(dir.path)", "--trust-anchor", CLIFixture.pki.ca.path] + CLIFixture.tokenArgs,
                                   stdin: lines.joined(separator: "\n") + "\n")
        XCTAssertEqual(r.status, 0, r.stderr)
        let replies = r.stdout.split(separator: "\n").compactMap { JSON.parse(String($0)) as? [String: Any] }
        XCTAssertEqual(replies.compactMap { $0["id"] as? Int }, [1, 2, 3, 4, 5, 6], "one reply per request, none for the notification")
        XCTAssertFalse(r.stderr.contains("1234"))

        let initialize = replies[0]["result"] as? [String: Any]
        XCTAssertEqual(initialize?["protocolVersion"] as? String, "2025-11-25")
        let tools = (replies[1]["result"] as? [String: Any])?["tools"] as? [[String: Any]]
        XCTAssertEqual(tools?.count, 4)
        let verify = (replies[2]["result"] as? [String: Any])?["structuredContent"] as? [String: Any]
        XCTAssertEqual(verify?["verdict"] as? String, "valid")
        XCTAssertNil(verify?["file"], "results name files by root and path only")
        XCTAssertEqual((replies[3]["result"] as? [String: Any])?["isError"] as? Bool, true)
        XCTAssertEqual(((replies[4]["result"] as? [String: Any])?["supportedVersions"] as? [String])?.first, "2026-07-28")
        let certs = ((replies[5]["result"] as? [String: Any])?["structuredContent"] as? [String: Any])?["certificates"] as? [[String: Any]]
        XCTAssertEqual(certs?.first?["sha256"] as? String, CLIFixture.leafSHA)
    }

    func testServerRefusesToStartWithHalfOfTheUnattendedSettings() throws {
        let dir = CLIFixture.folder()
        let r = try CLIFixture.run(["mcp", "--root", "w=\(dir.path)", "--allow-unattended-signing", "--certificate-sha256", CLIFixture.leafSHA], stdin: "")
        XCTAssertEqual(r.status, 1)
        XCTAssertTrue(r.stderr.contains("--output-dir"))
        XCTAssertEqual(try CLIFixture.run(["mcp", "--root", "w=relative"], stdin: "").status, 1)
    }

    /// The real keychain path, end to end. Skipped where no login keychain can be written without a prompt.
    func testUnattendedSigningReadsThePINFromTheKeychain() throws {
        // Writes a temporary item to the developer's real login keychain, which can raise a password
        // prompt, so it only runs when asked for.
        guard ProcessInfo.processInfo.environment["SEMNA_KEYCHAIN_TESTS"] == "1" else {
            throw XCTSkip("Set SEMNA_KEYCHAIN_TESTS=1 to run the login-keychain test.")
        }
        let docs = CLIFixture.folder(), out = CLIFixture.folder()
        chmod(out.path, 0o700)
        try CLIFixture.pdf().write(to: docs.appendingPathComponent("a.pdf"))
        let service = "semna-cli-test-\(UUID().uuidString.prefix(8))"
        do {
            try CLIFixture.shell(["security", "add-generic-password", "-A", "-s", service, "-a", "mock", "-w", "1234"], in: docs)
        } catch {
            throw XCTSkip("Cannot write a test item to the login keychain here: \(error)")
        }
        defer { _ = try? CLIFixture.shell(["security", "delete-generic-password", "-s", service, "-a", "mock"], in: docs) }
        let call = #"{"jsonrpc":"2.0","id":1,"method":"tools/call","params":{"name":"sign_document","arguments":{"root":"d","path":"a.pdf","format":"pades"},"_meta":{"io.modelcontextprotocol/protocolVersion":"2026-07-28","io.modelcontextprotocol/clientCapabilities":{}}}}"#
        let r = try CLIFixture.run(["mcp", "--root", "d=\(docs.path)", "--allow-unattended-signing", "--certificate-sha256", CLIFixture.leafSHA,
                                    "--output-dir", out.path, "--pin-source", "keychain:\(service):mock", "--no-timestamp"] + CLIFixture.tokenArgs,
                                   stdin: call + "\n")
        XCTAssertEqual(r.status, 0, r.stderr)
        let result = (JSON.parse(r.stdout.trimmingCharacters(in: .whitespacesAndNewlines)) as? [String: Any])?["result"] as? [String: Any]
        XCTAssertEqual(result?["isError"] as? Bool, false, r.stdout)
        XCTAssertTrue(FileManager.default.fileExists(atPath: out.appendingPathComponent("a-signed.pdf").path))
        XCTAssertFalse(r.stdout.contains("\"1234\"") || r.stderr.contains("1234"), "the PIN never appears in results or logs")
    }
}
