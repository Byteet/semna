import Darwin
import Foundation
import XCTest
@testable import SemnaCLIKit
import SemnaCore

/// The built semna-cli and its MCP server fed broken and hostile input. Nothing may crash, every failure must be a
/// documented exit code, and no PIN may appear in any output.
final class HostileInputTests: XCTestCase {
    struct Outcome {
        let crashed: Bool
        let status: Int32
        let stdout: String
        let stderr: String
    }

    /// Runs semna-cli, telling a crash (an uncaught signal) apart from an exit code.
    func run(_ args: [String], stdin: Data = Data(), timeout: TimeInterval = 60) throws -> Outcome {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: CLIFixture.binary)
        p.arguments = args
        p.environment = ["MOCK_TOKEN_DIR": CLIFixture.pki.dir.path, "PATH": "/usr/bin:/bin"]
        let input = Pipe(), out = Pipe(), err = Pipe()
        p.standardInput = input
        p.standardOutput = out
        p.standardError = err
        try p.run()
        // Reading both pipes on their own threads, so a large reply cannot fill a pipe and stall the child.
        let o = OutBox(), e = OutBox()
        let group = DispatchGroup()
        for (box, pipe) in [(o, out), (e, err)] {
            group.enter()
            DispatchQueue.global().async { box.value = pipe.fileHandleForReading.readDataToEndOfFile(); group.leave() }
        }
        input.fileHandleForWriting.write(stdin)
        try? input.fileHandleForWriting.close()
        if group.wait(timeout: .now() + timeout) == .timedOut { p.terminate(); XCTFail("semna-cli hung: \(args)") }
        p.waitUntilExit()
        return Outcome(crashed: p.terminationReason == .uncaughtSignal, status: p.terminationStatus,
                       stdout: String(decoding: o.value ?? Data(), as: UTF8.self), stderr: String(decoding: e.value ?? Data(), as: UTF8.self))
    }

    var dir: URL!
    override func setUpWithError() throws { dir = CLIFixture.folder() }
    func path(_ name: String) -> String { dir.appendingPathComponent(name).path }

    /// Hostile documents of every kind Semna reads.
    func writeHostileFiles() throws -> [String] {
        let pdf = CLIFixture.pdf()
        var files: [(String, Data)] = [
            ("empty.pdf", Data()),
            ("truncated.pdf", pdf.prefix(pdf.count / 2)),
            ("inf-prev.pdf", Data("%PDF-1.7\n1 0 obj\n<</Type /Catalog /Pages 2 0 R>>\nendobj\nxref\n0 2\n0000000000 65535 f \n0000000009 00000 n \ntrailer\n<</Size 2 /Root 1 0 R /Prev 1e400>>\nstartxref\n58\n%%EOF\n".utf8)),
            ("negative-xref.pdf", Data("%PDF-1.7\nxref\n0 -1\ntrailer\n<</Root 1 0 R>>\nstartxref\n9\n%%EOF\n".utf8)),
            ("byterange.pdf", Data("%PDF-1.7\n1 0 obj\n<</Type /Catalog /Pages 2 0 R /AcroForm <</Fields [3 0 R]>>>>\nendobj\n2 0 obj\n<</Type /Pages /Kids [] /Count 0>>\nendobj\n3 0 obj\n<</FT /Sig /V <</ByteRange [0 1 9223372036854775807 9223372036854775807] /Contents <00>>>>>\nendobj\n".utf8)),
            ("doctype.xml", Data("<?xml version=\"1.0\"?><!--\(String(repeating: "x", count: 5000))--><!DOCTYPE a [<!ENTITY e \"x\">]><a>&e;</a>".utf8)),
            ("garbage.p7s", Data([0x30, 0x88, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0x06, 0x09] + Array(DER.oid(OID.signedData).dropFirst(2)))),
            ("deep.p7m", Data(Array(repeating: [UInt8](arrayLiteral: 0x30, 0x80), count: 5000).flatMap { $0 })),
            ("random.bin", Data((0..<4096).map { UInt8(truncatingIfNeeded: $0 &* 2654435761 >> 7) })),
        ]
        // The byterange file needs a real cross reference table to be read at all.
        var b = files[4].1
        let offsets = [9, b.range(of: Data("2 0 obj".utf8))!.lowerBound, b.range(of: Data("3 0 obj".utf8))!.lowerBound]
        let xref = b.count
        b.append(Data("xref\n0 4\n0000000000 65535 f \n".utf8))
        for o in offsets { b.append(Data(String(format: "%010d 00000 n \n", o).utf8)) }
        b.append(Data("trailer\n<</Size 4 /Root 1 0 R>>\nstartxref\n\(xref)\n%%EOF\n".utf8))
        files[4].1 = b
        for (name, data) in files { try data.write(to: dir.appendingPathComponent(name)) }
        // Special files: a folder, a link to a device, a FIFO, a missing file, and a very long Unicode name.
        try FileManager.default.createDirectory(at: dir.appendingPathComponent("folder.pdf"), withIntermediateDirectories: false)
        try FileManager.default.createSymbolicLink(atPath: path("zero.pdf"), withDestinationPath: "/dev/zero")
        XCTAssertEqual(mkfifo(path("fifo.pdf"), 0o600), 0)
        let long = String(repeating: "ș", count: 120) + ".pdf"
        try pdf.write(to: dir.appendingPathComponent(long))
        return files.map(\.0) + ["folder.pdf", "zero.pdf", "fifo.pdf", "missing.pdf", long]
    }

    func testVerifyNeverCrashesOnHostileFiles() throws {
        for name in try writeHostileFiles() {
            let r = try run(["verify", path(name), "--json", "--no-app-settings"])
            XCTAssertFalse(r.crashed, "\(name) crashed semna-cli: \(r.stderr)")
            XCTAssertTrue([0, 1, 2].contains(r.status), "\(name): exit \(r.status) \(r.stderr)")
            if r.status != 1 { XCTAssertNotNil(JSON.parse(r.stdout), "\(name): JSON on stdout") }
        }
    }

    func testSigningHostileFilesFailsBeforeThePINAndNeverLeaksIt() throws {
        let pin = "7391-pin-7391"
        for name in try writeHostileFiles() {
            let r = try run(["sign", path(name), "--format", "pades", "--no-timestamp", "--pin-stdin", "--json"] + CLIFixture.tokenArgs, stdin: Data((pin + "\n").utf8))
            XCTAssertFalse(r.crashed, "\(name) crashed semna-cli: \(r.stderr)")
            XCTAssertNotEqual(r.status, 0, name)
            XCTAssertFalse(r.stdout.contains(pin) || r.stderr.contains(pin), "\(name): the PIN must never be echoed")
        }
        // The long Unicode name is a valid PDF, so it reaches the token, where the wrong PIN is refused (exit 3).
        let long = String(repeating: "ș", count: 120) + ".pdf"
        let wrong = try run(["sign", path(long), "--no-timestamp", "--pin-stdin", "--json"] + CLIFixture.tokenArgs, stdin: Data((pin + "\n").utf8))
        XCTAssertEqual(wrong.status, ExitCode.wrongPIN.rawValue, wrong.stderr)
        XCTAssertFalse(wrong.stdout.contains(pin) || wrong.stderr.contains(pin))
        // And a right PIN signs it, even with a name at the file system's length limit after "-signed" is added.
        let ok = try run(["sign", path(long), "--no-timestamp", "--pin-stdin", "--json"] + CLIFixture.tokenArgs, stdin: Data("1234\n".utf8))
        XCTAssertFalse(ok.crashed)
        XCTAssertTrue([0, 1].contains(ok.status), ok.stderr)
    }

    func testPINInputEdgeCases() throws {
        try CLIFixture.pdf().write(to: dir.appendingPathComponent("a.pdf"))
        let cases: [(String, Data)] = [
            ("empty", Data()), ("only newline", Data("\n".utf8)), ("too long", Data(repeating: 0x31, count: 5000)),
            ("NUL bytes", Data([0x31, 0, 0x32, 0x0A])), ("invalid UTF-8", Data([0xFF, 0xFE, 0x0A])), ("CRLF", Data("1234\r\n".utf8)),
        ]
        for (name, stdin) in cases {
            let r = try run(["sign", path("a.pdf"), "--no-timestamp", "--pin-stdin", "--json"] + CLIFixture.tokenArgs, stdin: stdin)
            XCTAssertFalse(r.crashed, name)
            XCTAssertTrue(name == "CRLF" ? r.status == 0 : [1, 3].contains(r.status), "\(name): exit \(r.status) \(r.stderr)")
        }
    }

    func testOutputProblemsAreReportedNotCrashes() throws {
        try CLIFixture.pdf().write(to: dir.appendingPathComponent("a.pdf"))
        let locked = dir.appendingPathComponent("locked")
        try FileManager.default.createDirectory(at: locked, withIntermediateDirectories: false)
        chmod(locked.path, 0o500)
        defer { chmod(locked.path, 0o700) }
        for out in [locked.appendingPathComponent("a-signed.pdf").path, path("nowhere/a-signed.pdf"), path(String(repeating: "x", count: 300) + ".pdf")] {
            let r = try run(["sign", path("a.pdf"), out, "--no-timestamp", "--pin-stdin", "--json"] + CLIFixture.tokenArgs, stdin: Data("1234\n".utf8))
            XCTAssertFalse(r.crashed, out)
            XCTAssertEqual(r.status, 1, "\(out): \(r.stderr)")
        }
        let decrypt = try run(["decrypt", path("a.pdf"), locked.appendingPathComponent("plain").path, "--password-stdin"], stdin: Data("pw\n".utf8))
        XCTAssertFalse(decrypt.crashed)
        XCTAssertNotEqual(decrypt.status, 0)
    }

    func testDecryptingHostileFilesFails() throws {
        for name in try writeHostileFiles() {
            let r = try run(["decrypt", path(name), path(name + ".out"), "--password-stdin"], stdin: Data("secret-pw\n".utf8))
            XCTAssertFalse(r.crashed, "\(name): \(r.stderr)")
            XCTAssertTrue([1, 3].contains(r.status), "\(name): exit \(r.status) \(r.stderr)")
            XCTAssertFalse(r.stderr.contains("secret-pw"))
        }
    }

    func testBadArguments() throws {
        let cases: [[String]] = [
            ["sign"], ["sign", "--page", "0", "x.pdf"], ["sign", "x.pdf", "--page", "99999999999999999999999", "--stamp"], ["verify", "--json=1", "x"],
            ["mcp", "--max-file-size", "-1", "--root", "a=/tmp"], ["mcp", "--root", "=\(dir.path)"],
            ["mcp", "--root", "a=\(dir.path)", "--root", "a=\(dir.path)"], ["decrypt", "a", "b", "--pin", "1234"], ["sign", "--", "-", "--json"],
            ["sign", path("x.pdf"), "--tsa", "http://127.0.0.1:99999/", "--pin-stdin"] + CLIFixture.tokenArgs,
            // A certificate "file" that never ends, or never starts: these used to hang reading.
            ["verify", path("x.pdf"), "--trust-anchor", "/dev/zero"], ["verify", path("x.pdf"), "--trust-anchor", path("anchor.fifo")],
            ["encrypt", path("x.pdf"), path("x.p7m"), "--cert", "/dev/zero"],
        ]
        try CLIFixture.pdf().write(to: dir.appendingPathComponent("x.pdf"))
        XCTAssertEqual(mkfifo(path("anchor.fifo"), 0o600), 0)
        for args in cases {
            let r = try run(args, stdin: Data("1234\n".utf8))
            XCTAssertFalse(r.crashed, "\(args)")
            XCTAssertNotEqual(r.status, 0, "\(args): \(r.stdout)")
        }
    }

    /// The MCP server over its pipe, fed broken JSON-RPC. One answer per request, and the server keeps going.
    func testMCPServerSurvivesHostileMessages() throws {
        let hostile = try writeHostileFiles()
        let meta = #""_meta":{"io.modelcontextprotocol/protocolVersion":"2026-07-28","io.modelcontextprotocol/clientCapabilities":{}}"#
        var lines: [String] = [
            "", "   ", "{", "[]", "[1,2]", "null", "42", "\"str\"", "{}", #"{"jsonrpc":"2.0"}"#, #"{"jsonrpc":"1.0","id":1,"method":"ping"}"#,
            #"{"jsonrpc":"2.0","id":{"a":1},"method":"ping"}"#, #"{"jsonrpc":"2.0","id":null,"method":"ping"}"#, #"{"jsonrpc":"2.0","id":true,"method":"ping"}"#,
            #"{"jsonrpc":"2.0","id":1e400,"method":"ping"}"#, #"{"jsonrpc":"2.0","id":-0,"method":"ping","params":[]}"#,
            #"{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"verify_document","arguments":"x",\#(meta)}}"#,
            #"{"jsonrpc":"2.0","id":3,"method":"tools/call","params":{"name":"verify_document","arguments":{"root":1,"path":[]},\#(meta)}}"#,
            #"{"jsonrpc":"2.0","id":4,"method":"tools/call","params":{"name":"verify_document","arguments":{"root":"w","path":"\u0000"},\#(meta)}}"#,
            #"{"jsonrpc":"2.0","id":5,"method":"tools/call","params":{"name":"verify_document","arguments":{"root":"w","path":"/etc/passwd"},\#(meta)}}"#,
            #"{"jsonrpc":"2.0","id":6,"method":"tools/call","params":{"name":"prepare_signing","arguments":{"root":"w","path":"zero.pdf"},\#(meta)}}"#,
            #"{"jsonrpc":"2.0","id":7,"method":"tools/call","params":{"name":"sign_document","arguments":{"root":"w","path":"x"},\#(meta)}}"#,
            #"{"jsonrpc":"2.0","id":8,"method":"tools/call","params":{"_meta":{"io.modelcontextprotocol/protocolVersion":7}}}"#,
            "{\"jsonrpc\":\"2.0\",\"id\":9,\"method\":\"" + String(repeating: "m", count: 100_000) + "\"}",
            String(repeating: "[", count: 100_000),
            "{\"jsonrpc\":\"2.0\",\"id\":10,\"method\":\"ping\",\"params\":{\"a\":" + String(repeating: "{\"a\":", count: 2000) + "1" + String(repeating: "}", count: 2001) + "}",
        ]
        for (i, name) in hostile.enumerated() {
            lines.append(#"{"jsonrpc":"2.0","id":\#(100 + i),"method":"tools/call","params":{"name":"verify_document","arguments":{"root":"w","path":"\#(name)"},\#(meta)}}"#)
        }
        lines.append(#"{"jsonrpc":"2.0","id":999,"method":"ping","params":{\#(meta)}}"#)
        var stdin = Data(lines.joined(separator: "\n").utf8)
        stdin.append(contentsOf: [0x0A, 0xFF, 0xFE, 0xC3, 0x28, 0x0A]) // A line that is not UTF-8.
        let r = try run(["mcp", "--root", "w=\(dir.path)"] + CLIFixture.tokenArgs, stdin: stdin, timeout: 120)
        XCTAssertFalse(r.crashed, r.stderr)
        XCTAssertEqual(r.status, 0, r.stderr)
        let replies = r.stdout.split(separator: "\n").map { JSON.parse(String($0)) as? [String: Any] }
        XCTAssertFalse(replies.contains { $0 == nil }, "every line out is JSON")
        let ids = Set(replies.compactMap { $0?["id"] as? Int })
        XCTAssertTrue(ids.isSuperset(of: Set((0..<hostile.count).map { 100 + $0 }).union([999])), "the server answered to the end")
    }
}

/// A reader that goes away. FileHandle.write raised an Objective-C exception on EPIPE, which aborted semna-cli.
final class ClosedOutputTests: XCTestCase {
    override func setUp() {
        // The test itself writes into a pipe whose reader may be gone, and must not be killed for it.
        signal(SIGPIPE, SIG_IGN)
    }

    /// Waits up to `timeout` for the process, killing it if it hangs.
    private func finish(_ p: Process, timeout: TimeInterval = 30) -> Bool {
        let deadline = Date().addingTimeInterval(timeout)
        while p.isRunning, Date() < deadline { usleep(20_000) }
        if p.isRunning { p.terminate(); p.waitUntilExit(); return false }
        return true
    }

    /// The MCP client closes its end while the server is in the middle of answering a flood of requests.
    func testMCPServerEndsQuietlyWhenTheClientClosesItsInput() throws {
        let dir = CLIFixture.folder()
        let p = Process()
        p.executableURL = URL(fileURLWithPath: CLIFixture.binary)
        p.arguments = ["mcp", "--root", "w=\(dir.path)"] + CLIFixture.tokenArgs
        p.environment = ["MOCK_TOKEN_DIR": CLIFixture.pki.dir.path, "PATH": "/usr/bin:/bin"]
        let input = Pipe(), output = Pipe()
        p.standardInput = input
        p.standardOutput = output
        p.standardError = FileHandle.nullDevice
        try p.run()

        // Many large replies (tools/list), written from another thread so neither side can stall the other.
        var requests = #"{"jsonrpc":"2.0","id":0,"method":"initialize","params":{"protocolVersion":"2025-11-25","capabilities":{}}}"# + "\n"
        for i in 1...3000 { requests += #"{"jsonrpc":"2.0","id":\#(i),"method":"tools/list"}"# + "\n" }
        let bytes = Array(requests.utf8)
        let inputFD = input.fileHandleForWriting.fileDescriptor
        let writer = DispatchGroup()
        writer.enter()
        DispatchQueue.global().async {
            var done = 0
            while done < bytes.count {
                let n = bytes.withUnsafeBytes { Darwin.write(inputFD, $0.baseAddress! + done, bytes.count - done) }
                if n <= 0 { break }
                done += n
            }
            try? input.fileHandleForWriting.close()
            writer.leave()
        }
        // Read the first part of the answer, then hang up mid-response.
        let first = output.fileHandleForReading.readData(ofLength: 4096)
        XCTAssertFalse(first.isEmpty, "the server had started answering")
        try output.fileHandleForReading.close()

        XCTAssertTrue(finish(p), "the server must notice and stop")
        XCTAssertEqual(p.terminationReason, .exit, "ended by itself, not by a signal or an uncaught exception")
        XCTAssertEqual(p.terminationStatus, 0)
        _ = writer.wait(timeout: .now() + 10)
    }

    /// Plain commands too: `semna capabilities | head -c1` must not abort.
    func testCommandsSurviveAClosedStdout() throws {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: CLIFixture.binary)
        p.arguments = ["capabilities", "--json"]
        let output = Pipe()
        p.standardOutput = output
        p.standardError = FileHandle.nullDevice
        try output.fileHandleForReading.close()
        try p.run()
        XCTAssertTrue(finish(p))
        XCTAssertEqual(p.terminationReason, .exit)
    }
}

private final class OutBox: @unchecked Sendable { var value: Data? }
