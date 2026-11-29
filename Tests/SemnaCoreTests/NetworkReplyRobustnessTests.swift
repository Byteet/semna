import CommonCrypto
import CoreGraphics
import Foundation
import Network
import XCTest
@testable import SemnaCore

final class HostileNetworkReplyTests: XCTestCase {
    func testNegativeContentLengthIsAnError() {
        XCTAssertThrowsError(try PlainHTTP.parse(Data("HTTP/1.1 200 OK\r\nContent-Length: -5\r\n\r\nabc".utf8)))
    }

    func testHugeChunkSizeIsAnError() {
        XCTAssertThrowsError(try PlainHTTP.parse(Data("HTTP/1.1 200 OK\r\nTransfer-Encoding: chunked\r\n\r\n7fffffffffffffff\r\nabc".utf8)))
        XCTAssertThrowsError(try PlainHTTP.parse(Data("HTTP/1.1 200 OK\r\nTransfer-Encoding: chunked\r\n\r\n-5\r\nabc".utf8)))
    }

    /// A CRL or OCSP link in a certificate, or a typo in Settings, with a port above 65535 trapped in UInt16(_:).
    func testOutOfRangePortIsAnError() throws {
        let url = try XCTUnwrap(URL(string: "http://127.0.0.1:99999/"))
        XCTAssertThrowsError(try PlainHTTP.send(method: "GET", url: url, body: nil, headers: [:], timeout: 1, limit: 10, proxy: nil))
        let proxied = try XCTUnwrap(URL(string: "http://ca.example.md/x.crl"))
        XCTAssertThrowsError(try PlainHTTP.send(method: "GET", url: proxied, body: nil, headers: [:], timeout: 1, limit: 10, proxy: ProxySettings(host: "127.0.0.1", port: 70000)))
    }
}

