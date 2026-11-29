import CommonCrypto
import CoreGraphics
import Foundation
import Network
import XCTest
@testable import SemnaCore

final class TokenRobustnessTests: XCTestCase {
    /// A reader appearing between the two C_GetSlotList calls used to make the whole driver look broken.
    func testSlotListThatGrowsBetweenCallsIsAskedAgain() {
        setenv("MOCK_TOKEN_SLOT_RACE", "1", 1)
        defer { unsetenv("MOCK_TOKEN_SLOT_RACE") }
        setenv("MOCK_TOKEN_DIR", Fixture.pki.dir.path, 1)
        let m = TokenManager(drivers: [Fixture.mockDriver])
        defer { m.shutdown() }
        for _ in 0..<3 {
            let scan = m.scan()
            XCTAssertEqual(scan.drivers.first?.state, .ready, "\(scan.drivers)")
            XCTAssertEqual(scan.tokens.count, 1)
        }
    }

    /// Pulling the token out after the PIN check, while the signature is made, is a clean "token removed".
    func testTokenRemovedWhileSigningIsReported() throws {
        let (m, token) = Fixture.manager()
        defer { m.shutdown() }
        let ref = Fixture.ref(token)
        try m.verifyPIN(ref, pin: Data("1234".utf8))
        let signer = try m.signer(for: ref, pin: Data("1234".utf8))
        setenv("MOCK_TOKEN_REMOVE_ON_SIGN", "1", 1)
        defer { unsetenv("MOCK_TOKEN_REMOVE_ON_SIGN") }
        XCTAssertThrowsError(try PDFSigner.sign(Fixture.simplePDF(), signer: signer, chain: [], options: PDFSignOptions(reason: "", location: ""))) { error in
            guard case SemnaError.tokenRemoved = error else { return XCTFail("\(error)") }
        }
    }

    /// A file that only starts like a fat binary, with a count of 4 billion slices, used to stall the token queue.
    func testJunkDriverHeaderIsReadQuickly() throws {
        let junk = Fixture.work.appendingPathComponent("junk-\(UUID().uuidString).dylib")
        try Data([0xCA, 0xFE, 0xBA, 0xBE, 0xFF, 0xFF, 0xFF, 0xFF] + [UInt8](repeating: 0, count: 64)).write(to: junk)
        defer { try? FileManager.default.removeItem(at: junk) }
        let start = Date()
        let scan = TokenManager(drivers: [junk.path]).scan()
        XCTAssertLessThan(Date().timeIntervalSince(start), 2)
        XCTAssertNotEqual(scan.drivers.first?.state, .ready)
    }
}

