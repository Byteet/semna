import Darwin
import Foundation
import XCTest
@testable import SemnaCLIKit
import SemnaCore

/// JSON-RPC handling, driven in process.
final class MCPProtocolTests: XCTestCase {
    var dir: URL!

    override func setUpWithError() throws {
        dir = CLIFixture.folder()
        try Data("hello".utf8).write(to: dir.appendingPathComponent("note.txt"))
    }

    func server(unattended: UnattendedConfig? = nil, opened: ((String) -> Void)? = nil) throws -> MCPServer {
        var config = MCPConfig(roots: try RootSet(specs: ["docs=\(dir.path)"]), context: CLIFixture.context(), unattended: unattended)
        config.log = { _ in }
        config.openInApp = { path in opened?(path) }
        return MCPServer(config: config)
    }

    func send(_ s: MCPServer, _ message: [String: Any]) -> [String: Any] {
        guard let line = s.handle(line: JSON.string(message, pretty: false)) else { return [:] }
        XCTAssertFalse(line.contains("\n"), "one message per line")
        return JSON.parse(line) as? [String: Any] ?? [:]
    }

    static let meta: [String: Any] = ["io.modelcontextprotocol/protocolVersion": MCPServer.modernVersion, "io.modelcontextprotocol/clientCapabilities": [:] as [String: Any]]

    func testLegacyHandshake() throws {
        let s = try server()
        let r = send(s, ["jsonrpc": "2.0", "id": 1, "method": "initialize", "params": ["protocolVersion": "2025-06-18", "capabilities": [:] as [String: Any], "clientInfo": ["name": "t", "version": "1"]]])
        let result = r["result"] as? [String: Any]
        XCTAssertEqual(result?["protocolVersion"] as? String, "2025-06-18", "a supported version is echoed")
        XCTAssertNotNil((result?["capabilities"] as? [String: Any])?["tools"])
        XCTAssertEqual((result?["serverInfo"] as? [String: Any])?["name"] as? String, "semna")
        XCTAssertNil(s.handle(line: #"{"jsonrpc":"2.0","method":"notifications/initialized"}"#), "notifications get no reply")
        let list = send(s, ["jsonrpc": "2.0", "id": "two", "method": "tools/list"])
        XCTAssertEqual(list["id"] as? String, "two")
        let names = ((list["result"] as? [String: Any])?["tools"] as? [[String: Any]])?.compactMap { $0["name"] as? String }
        XCTAssertEqual(names, ["capabilities", "list_certificates", "verify_document", "prepare_signing"], "sign_document is hidden unless enabled")
    }

    func testUnknownLegacyVersionGetsTheLatestLegacyOne() throws {
        let r = send(try server(), ["jsonrpc": "2.0", "id": 1, "method": "initialize", "params": ["protocolVersion": "1999-01-01"]])
        XCTAssertEqual((r["result"] as? [String: Any])?["protocolVersion"] as? String, MCPServer.legacyVersions[0])
    }

    func testModernRequestsCarryTheirVersion() throws {
        let s = try server()
        let discover = send(s, ["jsonrpc": "2.0", "id": 1, "method": "server/discover", "params": ["_meta": Self.meta]])
        let result = discover["result"] as? [String: Any]
        XCTAssertEqual(result?["resultType"] as? String, "complete")
        XCTAssertEqual((result?["supportedVersions"] as? [String])?.first, MCPServer.modernVersion)
        XCTAssertNotNil((result?["_meta"] as? [String: Any])?["io.modelcontextprotocol/serverInfo"])

        let list = send(s, ["jsonrpc": "2.0", "id": 2, "method": "tools/list", "params": ["_meta": Self.meta]])
        XCTAssertEqual(((list["result"] as? [String: Any])?["tools"] as? [Any])?.count, 4)

        let old = send(s, ["jsonrpc": "2.0", "id": 3, "method": "tools/list", "params": ["_meta": ["io.modelcontextprotocol/protocolVersion": "1900-01-01", "io.modelcontextprotocol/clientCapabilities": [:] as [String: Any]]]])
        let err = old["error"] as? [String: Any]
        XCTAssertEqual(err?["code"] as? Int, -32022)
        XCTAssertEqual((err?["data"] as? [String: Any])?["requested"] as? String, "1900-01-01")

        let noCaps = send(s, ["jsonrpc": "2.0", "id": 4, "method": "tools/list", "params": ["_meta": ["io.modelcontextprotocol/protocolVersion": MCPServer.modernVersion]]])
        XCTAssertEqual((noCaps["error"] as? [String: Any])?["code"] as? Int, -32602)
    }

    func testRequestsWithoutVersionOrHandshakeAreRejected() throws {
        let r = send(try server(), ["jsonrpc": "2.0", "id": 1, "method": "tools/list"])
        XCTAssertEqual((r["error"] as? [String: Any])?["code"] as? Int, -32602)
    }

    func testMalformedMessages() throws {
        let s = try server()
        XCTAssertEqual(((JSON.parse(s.handle(line: "{nope")!) as? [String: Any])?["error"] as? [String: Any])?["code"] as? Int, -32700)
        XCTAssertEqual(((JSON.parse(s.handle(line: "[]")!) as? [String: Any])?["error"] as? [String: Any])?["code"] as? Int, -32600)
        XCTAssertEqual(((JSON.parse(s.handle(line: #"{"jsonrpc":"1.0","id":1,"method":"ping"}"#)!) as? [String: Any])?["error"] as? [String: Any])?["code"] as? Int, -32600)
        XCTAssertEqual(((JSON.parse(s.handle(line: #"{"jsonrpc":"2.0","id":null,"method":"ping"}"#)!) as? [String: Any])?["error"] as? [String: Any])?["code"] as? Int, -32600)
        XCTAssertNil(s.handle(line: ""))
        XCTAssertNil(s.handle(line: #"{"jsonrpc":"2.0","id":9,"result":{}}"#), "responses are ignored")
        let unknown = send(s, ["jsonrpc": "2.0", "id": 5, "method": "resources/list", "params": ["_meta": Self.meta]])
        XCTAssertEqual((unknown["error"] as? [String: Any])?["code"] as? Int, -32601)
        let tool = send(s, ["jsonrpc": "2.0", "id": 6, "method": "tools/call", "params": ["name": "sign_document", "arguments": [:] as [String: Any], "_meta": Self.meta]])
        XCTAssertEqual((tool["error"] as? [String: Any])?["code"] as? Int, -32602, "a hidden tool is an unknown tool")
    }

    func call(_ s: MCPServer, _ tool: String, _ args: [String: Any]) -> [String: Any] {
        let r = send(s, ["jsonrpc": "2.0", "id": 1, "method": "tools/call", "params": ["name": tool, "arguments": args, "_meta": Self.meta]])
        return r["result"] as? [String: Any] ?? [:]
    }

    func testToolErrorsAreResultsWithIsError() throws {
        let s = try server()
        let r = call(s, "verify_document", ["root": "docs", "path": "../etc/passwd"])
        XCTAssertEqual(r["isError"] as? Bool, true)
        XCTAssertEqual(((r["structuredContent"] as? [String: Any])?["error"] as? [String: Any])?["kind"] as? String, "bad_path")
        let extra = call(s, "verify_document", ["root": "docs", "path": "note.txt", "evil": true])
        XCTAssertEqual(extra["isError"] as? Bool, true)
        let missing = call(s, "verify_document", ["root": "docs"])
        XCTAssertEqual(missing["isError"] as? Bool, true)
    }

    func testVerifyUnsignedFileSaysNone() throws {
        let r = call(try server(), "verify_document", ["root": "docs", "path": "note.txt"])
        let s = r["structuredContent"] as? [String: Any]
        XCTAssertEqual(s?["verdict"] as? String, "none")
        XCTAssertEqual(s?["valid"] as? Bool, false)
        XCTAssertEqual(r["isError"] as? Bool, false, "a verdict is a result, not an error")
    }

    func testPrepareSigningOpensOnlyConfinedFilesAndNeverSigns() throws {
        var opened: [String] = []
        let s = try server(opened: { opened.append($0) })
        let r = call(s, "prepare_signing", ["root": "docs", "path": "note.txt"])
        let out = r["structuredContent"] as? [String: Any]
        XCTAssertEqual(out?["signed"] as? Bool, false)
        XCTAssertEqual(out?["human_action_required"] as? Bool, true)
        XCTAssertEqual(opened, [RootSet.realPath(dir.appendingPathComponent("note.txt").path)!])
        _ = call(s, "prepare_signing", ["root": "docs", "path": "../../etc/hosts"])
        XCTAssertEqual(opened.count, 1, "nothing outside the root reaches the app")
    }

    func testListCertificatesHidesPersonalIdentifiers() throws {
        let r = call(try server(), "list_certificates", [:])
        let text = ((r["content"] as? [[String: Any]])?.first?["text"] as? String) ?? ""
        let certs = (r["structuredContent"] as? [String: Any])?["certificates"] as? [[String: Any]]
        XCTAssertEqual(certs?.first?["sha256"] as? String, CLIFixture.leafSHA)
        XCTAssertFalse(text.contains("2002002002002"), "the subject serial number (IDNP) is not shown to the model")
        XCTAssertNil(certs?.first?["subject_serial_number"])
    }
}

/// Unattended signing, in process with an injected PIN so no keychain is involved.
final class UnattendedSigningTests: XCTestCase {
    var docs: URL!
    var out: URL!
    var original: Data!

    override func setUpWithError() throws {
        docs = CLIFixture.folder()
        out = CLIFixture.folder()
        chmod(out.path, 0o700)
        original = CLIFixture.pdf()
        try original.write(to: docs.appendingPathComponent("offer.pdf"))
        try Data("plain text".utf8).write(to: docs.appendingPathComponent("note.txt"))
    }

    func server(sha: String = CLIFixture.leafSHA, pin: String = "1234", reads: Box? = nil) throws -> MCPServer {
        let u = try UnattendedConfig.parse(allow: true, certificate: sha, outputDir: out.path, pinSource: "keychain:semna-test:mock")!
        var config = MCPConfig(roots: try RootSet(specs: ["docs=\(docs.path)"]), context: CLIFixture.context(), unattended: u)
        config.log = { _ in }
        config.timestampServer = nil
        config.readPIN = { _ in reads?.count += 1; return Data(pin.utf8) }
        return MCPServer(config: config)
    }

    final class Box { var count = 0 }

    func sign(_ s: MCPServer, _ path: String, _ format: String) -> (ok: Bool, value: [String: Any]) {
        let r = s.callTool("sign_document", ["root": "docs", "path": path, "format": format])
        return (r["isError"] as? Bool == false, r["structuredContent"] as? [String: Any] ?? [:])
    }

    func testSignsEveryFormatIntoTheOutputFolder() throws {
        let s = try server()
        XCTAssertTrue(s.toolDefinitions().contains { $0["name"] as? String == "sign_document" })
        for (path, format, name) in [("offer.pdf", "pades", "offer-signed.pdf"), ("note.txt", "xades", "note-signature.xml"), ("note.txt", "cades", "note.txt.p7s")] {
            let r = sign(s, path, format)
            XCTAssertTrue(r.ok, "\(format): \(r.value)")
            XCTAssertEqual(r.value["output_file"] as? String, name)
            let written = out.appendingPathComponent(name)
            let data = try Data(contentsOf: written)
            XCTAssertEqual(r.value["sha256"] as? String, HashAlgorithm.sha256.hash(data).hex)
            let result = try Verification.verify(data, fileName: name, originals: .init(lookup: { try? Data(contentsOf: self.docs.appendingPathComponent($0)) }),
                                                 store: CLIFixture.context().trustStore, checkRevocation: false)
            XCTAssertEqual(result.verdict, .valid, format)
            XCTAssertFalse(JSON.string(r.value).contains("\"1234\""), "the PIN never appears in a result")
        }
        XCTAssertFalse(FileManager.default.fileExists(atPath: out.appendingPathComponent(UnattendedConfig.lockName).path), "success removes the lock")
        // Never overwrites: a second signature gets the next name.
        XCTAssertEqual(sign(s, "offer.pdf", "pades").value["output_file"] as? String, "offer-signed-2.pdf")
        XCTAssertEqual(try Data(contentsOf: docs.appendingPathComponent("offer.pdf")), original, "the original is never touched")
    }

    func testWrongPINLeavesTheLockAndStopsFurtherAttempts() throws {
        let reads = Box()
        let bad = try server(pin: "0000", reads: reads)
        let first = sign(bad, "offer.pdf", "pades")
        XCTAssertFalse(first.ok)
        XCTAssertEqual((first.value["error"] as? [String: Any])?["kind"] as? String, "wrong_pin")
        let lock = out.appendingPathComponent(UnattendedConfig.lockName)
        let record = try String(contentsOf: lock, encoding: .utf8)
        XCTAssertTrue(record.contains("wrong_pin"))
        XCTAssertFalse(record.contains("0000"), "the lock never holds the PIN")
        XCTAssertEqual(reads.count, 1)

        // Even with the right PIN, nothing runs until a person deletes the lock, and the PIN is not read.
        let goodReads = Box()
        let good = try server(reads: goodReads)
        let second = sign(good, "offer.pdf", "pades")
        XCTAssertFalse(second.ok)
        XCTAssertEqual((second.value["error"] as? [String: Any])?["kind"] as? String, "locked")
        XCTAssertEqual(goodReads.count, 0)
        XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: out.path), [UnattendedConfig.lockName], "nothing was signed")

        // The token now reports a failed attempt, so unattended signing refuses even after the lock is cleared.
        try FileManager.default.removeItem(at: lock)
        let third = sign(good, "offer.pdf", "pades")
        XCTAssertEqual((third.value["error"] as? [String: Any])?["kind"] as? String, "pin_attempts_low")
        XCTAssertEqual(goodReads.count, 0)
        // A person signing once resets the counter, as on a real token.
        let ctx = CLIFixture.context()
        let choice = try ctx.choose(sha256: CLIFixture.leafSHA, purpose: .sign)
        try ctx.manager.verifyPIN(choice.ref, pin: Data("1234".utf8))
        XCTAssertTrue(sign(good, "offer.pdf", "pades").ok)
    }

    func testOtherCertificateIsRefusedBeforeThePINIsRead() throws {
        let reads = Box()
        let s = try server(sha: String(repeating: "0", count: 64), reads: reads)
        let r = sign(s, "offer.pdf", "pades")
        XCTAssertEqual((r.value["error"] as? [String: Any])?["kind"] as? String, "certificate_not_found")
        XCTAssertEqual(reads.count, 0)
        XCTAssertFalse(FileManager.default.fileExists(atPath: out.appendingPathComponent(UnattendedConfig.lockName).path))
    }

    func testInputProblemsAreRefusedBeforeAnyTokenWork() throws {
        let reads = Box()
        let s = try server(reads: reads)
        XCTAssertEqual((sign(s, "note.txt", "pades").value["error"] as? [String: Any])?["kind"] as? String, "bad_input")
        XCTAssertEqual((sign(s, "../x.pdf", "pades").value["error"] as? [String: Any])?["kind"] as? String, "bad_path")
        XCTAssertEqual((sign(s, "offer.pdf", "pdf").value["error"] as? [String: Any])?["kind"] as? String, "bad_arguments")
        XCTAssertEqual(reads.count, 0)
    }

    func testDisabledServerRefuses() throws {
        var config = MCPConfig(roots: try RootSet(specs: ["docs=\(docs.path)"]), context: CLIFixture.context())
        config.log = { _ in }
        let r = MCPServer(config: config).callTool("sign_document", ["root": "docs", "path": "offer.pdf", "format": "pades"])
        XCTAssertEqual(r["isError"] as? Bool, true)
    }
}
