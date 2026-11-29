import CommonCrypto
import CoreGraphics
import Foundation
import Network
import XCTest
@testable import SemnaCore

final class HostileCryptoInputTests: XCTestCase {
    /// CommonCrypto reads a whole block of IV. A short IV from a file read past the buffer (seen with ASan).
    func testShortIVsAreRefused() {
        let key = Data(repeating: 1, count: 32)
        XCTAssertNil(AES.cbc(encrypt: false, key: key, iv: Data([1, 2, 3]), input: Data(count: 16)))
        XCTAssertNil(AES.cbc(encrypt: true, key: key, iv: Data(), input: Data(count: 16)))
        XCTAssertNil(LegacyCipher.decrypt(algorithm: CCAlgorithm(kCCAlgorithm3DES), key: Data(repeating: 1, count: 24), iv: Data([1]), input: Data(count: 16)))
    }

    func testEnvelopeWithAShortIVIsRefused() throws {
        let (manager, signer) = try Fixture.signer()
        defer { manager.shutdown() }
        let envelope = try CMS.envelop(Data("secret".utf8), recipient: signer.certificate)
        // Shrink the 16 byte IV OCTET STRING to 2 bytes, fixing every enclosing length.
        let root = try ASN1.parse(envelope)
        let env = try root.child(1).child(0)
        let content = try env.child(2)
        let alg = try content.child(1)
        let shortAlg = DER.sequence(try alg.child(0).raw, DER.octet(Data([1, 2])))
        let newContent = DER.sequence(try content.child(0).raw, shortAlg, try content.child(2).raw)
        let newEnv = DER.sequence(try env.child(0).raw, try env.child(1).raw, newContent)
        let hostile = DER.sequence(try root.child(0).raw, DER.context(0, newEnv))
        XCTAssertThrowsError(try CMS.openEnvelope(hostile, signer: signer))
    }
}

final class HostileASN1Tests: XCTestCase {
    /// Nesting is refused at 64 levels, which fits a background thread's stack even with sanitizer-sized frames.
    func testDeepNestingFailsCleanlyOnASmallStack() {
        let definite = (0..<10_000).reduce(Data([0x05, 0x00])) { inner, _ in DER.sequence(inner) }
        let indefinite = Data(Array(repeating: [UInt8](arrayLiteral: 0x30, 0x80), count: 100_000).flatMap { $0 })
        onSmallStack {
            XCTAssertNil(try? ASN1.parse(definite))
            XCTAssertNil(try? ASN1.parse(indefinite))
            XCTAssertNil(try? CMS.parseSignedData(indefinite))
        }
    }
}

final class HostileXMLTests: XCTestCase {
    /// The DOCTYPE check only looked at ASCII bytes in the first 4 KB.
    func testDoctypeAfterALongCommentIsRefused() {
        let xml = "<?xml version=\"1.0\"?><!--" + String(repeating: "x", count: 5000) + "--><!DOCTYPE a [<!ENTITY e \"boom\">]><a>&e;</a>"
        XCTAssertThrowsError(try XMLDoc(Data(xml.utf8)))
        XCTAssertFalse(XAdES.looksLikeSignature(Data(xml.utf8)))
    }

    func testDoctypeInUTF16IsRefused() throws {
        let xml = "<?xml version=\"1.0\" encoding=\"UTF-16\"?><!DOCTYPE a [<!ENTITY e \"boom\">]><a>&e;</a>"
        let utf16 = try XCTUnwrap(xml.data(using: .utf16))
        XCTAssertThrowsError(try XMLDoc(utf16))
        XCTAssertNil(SignXMLReader.parse(utf16), "the browser link's reader refuses it too")
    }

    func testBillionLaughsIsRefusedQuickly() throws {
        var dtd = "<!ENTITY a0 \"lol\">"
        for i in 1...12 { dtd += "<!ENTITY a\(i) \"" + String(repeating: "&a\(i - 1);", count: 10) + "\">" }
        let body = "<!--" + String(repeating: " ", count: 5000) + "--><!DOCTYPE r [\(dtd)]><r>&a12;</r>"
        let start = Date()
        XCTAssertThrowsError(try XMLDoc(Data(body.utf8)))
        XCTAssertNil(SignXMLReader.parse(try XCTUnwrap(("<?xml version=\"1.0\" encoding=\"UTF-16\"?>" + body).data(using: .utf16))))
        XCTAssertLessThan(Date().timeIntervalSince(start), 5)
    }
}

