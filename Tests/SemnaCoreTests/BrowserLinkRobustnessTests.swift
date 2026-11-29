import CommonCrypto
import CoreGraphics
import Foundation
import Network
import XCTest
@testable import SemnaCore

final class BrowserLinkHostileRequestTests: XCTestCase {
    /// "?=" made the parser index an empty array, before any origin check: any web page could crash Semna.
    func testQueryPairsWithoutANameAreSkipped() throws {
        for target in ["/hello?=", "/hello?&=", "/hello?=x&a=1&==&b", "/hello?a=%zz", "/hello?" + String(repeating: "&", count: 1000)] {
            let r = try XCTUnwrap(BrowserLinkServer.parse(Data("GET \(target) HTTP/1.1\r\nHost: h\r\n\r\n".utf8)), target)
            XCTAssertEqual(r.path, "/hello")
            XCTAssertNil(r.query[""])
        }
        let r = try XCTUnwrap(BrowserLinkServer.parse(Data("GET /x?=x&a=1&b HTTP/1.1\r\n\r\n".utf8)))
        XCTAssertEqual(r.query, ["a": "1", "b": ""])
    }
}

/// The browser link as a black box: a real listener on loopback, spoken to over raw TCP.
final class BrowserLinkServerBlackBoxTests: XCTestCase {
    private static let site = "https://msign.gov.md"
    private var server: BrowserLinkServer!
    private var port: UInt16 = 0
    private var bridge: BrowserBridge!

    override func setUpWithError() throws {
        port = UInt16.random(in: 20000...29000)
        let leaf = Fixture.pki.leaf
        bridge = BrowserBridge(expectedHosts: ["localhost:\(port)"], allowed: { [Self.site] }, certificates: { [(leaf, "M")] },
                               approver: { _ in Data("SIGNED".utf8) }, consent: { _ in true })
        server = BrowserLinkServer(bridge: bridge)
        let ready = DispatchSemaphore(value: 0)
        server.onState = { if case .ready = $0 { ready.signal() } }
        try server.start(port: port, identity: nil)
        XCTAssertEqual(ready.wait(timeout: .now() + 5), .success)
    }

    override func tearDown() { server.stop() }

    /// Sends `bytes` (optionally in pieces, with pauses) and returns what came back before the server closed.
    private func exchange(_ pieces: [Data], pause: TimeInterval = 0, timeout: TimeInterval = 5) -> String {
        let done = DispatchSemaphore(value: 0)
        let box = Box<Data>()
        box.value = Data()
        let queue = DispatchQueue(label: "blackbox")
        let c = NWConnection(host: "127.0.0.1", port: NWEndpoint.Port(rawValue: port)!, using: .tcp)
        func receive() {
            c.receive(minimumIncompleteLength: 1, maximumLength: 1 << 16) { d, _, complete, error in
                if let d { box.value?.append(d) }
                if complete || error != nil { done.signal() } else { receive() }
            }
        }
        c.stateUpdateHandler = { state in
            switch state {
            case .ready:
                receive()
                queue.async {
                    for (i, p) in pieces.enumerated() {
                        if i > 0, pause > 0 { Thread.sleep(forTimeInterval: pause) }
                        c.send(content: p, completion: .contentProcessed { _ in })
                    }
                }
            case .failed, .cancelled: done.signal()
            default: break
            }
        }
        c.start(queue: queue)
        _ = done.wait(timeout: .now() + timeout)
        c.cancel()
        return String(decoding: box.value ?? Data(), as: UTF8.self)
    }

    private func request(_ text: String) -> String { exchange([Data(text.utf8)]) }

    private func post(_ body: String, type: String = "application/json") -> String {
        "POST /sign/data HTTP/1.1\r\nHost: localhost:\(port)\r\nOrigin: \(Self.site)\r\nContent-Type: \(type)\r\nContent-Length: \(Data(body.utf8).count)\r\n\r\n\(body)"
    }

    private var hello: String { "GET /hello HTTP/1.1\r\nHost: localhost:\(port)\r\nOrigin: \(Self.site)\r\n\r\n" }

    private func assertAlive(file: StaticString = #filePath, line: UInt = #line) {
        let r = request(hello)
        XCTAssertTrue(r.hasPrefix("HTTP/1.1 200") && r.hasSuffix("Hello world"), "server must still answer: \(r.prefix(80))", file: file, line: line)
    }

    func testMalformedRequestsGetAnAnswerAndTheServerLives() {
        let hostile = [
            "GET /hello?= HTTP/1.1\r\nHost: localhost:\(port)\r\nOrigin: \(Self.site)\r\n\r\n",
            "GET /?&=&==&=x HTTP/1.1\r\nHost: localhost:\(port)\r\n\r\n",
            "\r\n\r\n",
            "GARBAGE\r\n\r\n",
            "GET\r\n\r\n",
            "POST /sign/data HTTP/1.1\r\nHost: localhost:\(port)\r\nContent-Length: -1\r\n\r\n",
            "POST /sign/data HTTP/1.1\r\nHost: localhost:\(port)\r\nContent-Length: 99999999999999999999999\r\n\r\n",
            "POST /sign/data HTTP/1.1\r\nHost: localhost:\(port)\r\nTransfer-Encoding: chunked\r\n\r\n0\r\n\r\n",
            "GET /sign/data/PKCS11/\u{0}/xml HTTP/1.1\r\nHost: localhost:\(port)\r\nOrigin: \(Self.site)\r\n\r\n",
            "GET /\(String(repeating: "a/", count: 5000)) HTTP/1.1\r\nHost: localhost:\(port)\r\nOrigin: \(Self.site)\r\n\r\n",
            post("{\"data\":1"),
            post("{\"data\":\"\u{FF}\u{FE}\", \"signFormat\": 5}"),
            post("<a><data>\u{FF}\u{FE}</data></b>!!!!", type: "text/xml"),
            post("<?xml version=\"1.0\"?><!DOCTYPE a [<!ENTITY e \"x\">]><a><data>&e;</data></a>", type: "text/xml"),
            post(String(repeating: "<a>", count: 5000), type: "application/xml"),
        ]
        for h in hostile {
            let r = request(h)
            XCTAssertTrue(r.hasPrefix("HTTP/1.1 "), "every request gets an answer: \(h.prefix(60)) -> \(r.prefix(60))")
            XCTAssertFalse(r.hasPrefix("HTTP/1.1 2") && !h.contains("Origin: \(Self.site)"), "no success without an allowed origin")
        }
        XCTAssertTrue(request(String(repeating: "A", count: 70_000)).hasPrefix("HTTP/1.1 413"))
        let deep = Data(("{\"data\":" + String(repeating: "[", count: 100_000)).utf8)
        let r = exchange([Data("POST /sign/data HTTP/1.1\r\nHost: localhost:\(port)\r\nOrigin: \(Self.site)\r\nContent-Length: \(deep.count)\r\n\r\n".utf8), deep])
        XCTAssertTrue(r.hasPrefix("HTTP/1.1 400"), r)
        assertAlive()
    }

    /// A site that is not allowed is answered from its headers alone: it cannot make Semna hold a 64 MB body.
    func testDisallowedSitesAreRefusedBeforeTheirBody() {
        let start = Date()
        let r = exchange([Data("POST /sign/data HTTP/1.1\r\nHost: localhost:\(port)\r\nOrigin: https://evil.example\r\nContent-Type: text/plain\r\nContent-Length: 60000000\r\n\r\n".utf8), Data(count: 1000)], timeout: 10)
        XCTAssertTrue(r.hasPrefix("HTTP/1.1 401"), r)
        XCTAssertLessThan(Date().timeIntervalSince(start), 5)
        let rebound = exchange([Data("POST /sign/data HTTP/1.1\r\nHost: evil.example:\(port)\r\nOrigin: \(Self.site)\r\nContent-Length: 60000000\r\n\r\n".utf8)], timeout: 10)
        XCTAssertTrue(rebound.hasPrefix("HTTP/1.1 403"), rebound)
        XCTAssertTrue(bridge.log.contains { $0.origin == "https://evil.example" && $0.status == 401 }, "still recorded")
        assertAlive()
    }

    /// An allowed site's body is still awaited, so a request split across packets works.
    func testAllowedRequestsArrivingSlowlyStillWork() throws {
        let body = try JSONSerialization.data(withJSONObject: ["data": Data("challenge".utf8).base64EncodedString(), "signFormat": "XAdES"])
        let head = "POST /sign/data HTTP/1.1\r\nHost: localhost:\(port)\r\nOrigin: \(Self.site)\r\nContent-Type: application/json\r\nContent-Length: \(body.count)\r\n\r\n"
        let r = exchange([Data(head.utf8), body.prefix(5), body.dropFirst(5)], pause: 0.2)
        XCTAssertTrue(r.hasPrefix("HTTP/1.1 201"), r)
    }

    /// Clients that stall or flood in parallel do not block anyone else.
    func testSlowAndConcurrentClientsDoNotStopTheServer() {
        // Three clients that send half a request and go silent.
        let silent = (0..<3).map { _ -> NWConnection in
            let c = NWConnection(host: "127.0.0.1", port: NWEndpoint.Port(rawValue: port)!, using: .tcp)
            c.stateUpdateHandler = { if case .ready = $0 { c.send(content: Data("GET /hel".utf8), completion: .contentProcessed { _ in }) } }
            c.start(queue: .global())
            return c
        }
        defer { silent.forEach { $0.cancel() } }
        let lock = NSLock()
        var answered = 0
        DispatchQueue.concurrentPerform(iterations: 40) { i in
            let text: String
            switch i % 4 {
            case 0: text = hello
            case 1: text = "GET /certificates HTTP/1.1\r\nHost: localhost:\(port)\r\nOrigin: https://evil.example\r\n\r\n"
            case 2: text = "GET /?= HTTP/1.1\r\n\r\n"
            default: text = "OPTIONS /sign/data HTTP/1.1\r\nHost: localhost:\(port)\r\nOrigin: \(Self.site)\r\n\r\n"
            }
            if request(text).hasPrefix("HTTP/1.1 ") { lock.lock(); answered += 1; lock.unlock() }
        }
        XCTAssertEqual(answered, 40)
        assertAlive()
    }
}
