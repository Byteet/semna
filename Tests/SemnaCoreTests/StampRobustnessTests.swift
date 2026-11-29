import CommonCrypto
import CoreGraphics
import Foundation
import Network
import XCTest
@testable import SemnaCore

final class StampGeometryTests: XCTestCase {
    private let content = StampContent(title: "T", signerName: "Ștefan", dateLine: "d", detailLine: "x", issuerLine: "i")

    /// Int(inf) trapped, a zero box looped forever fitting text, and a huge one asked for gigabytes.
    func testImpossibleSizesAreRefused() {
        for size in [CGSize(width: CGFloat.infinity, height: 56), CGSize(width: 196, height: CGFloat.nan), CGSize(width: 0, height: 0),
                     CGSize(width: -10, height: 56), CGSize(width: 1e12, height: 1e12)] {
            XCTAssertThrowsError(try StampRenderer.renderRaster(content, size: size), "\(size)")
        }
    }

    func testVeryLargeStampsAreRenderedAtLowerResolution() throws {
        let r = try StampRenderer.renderRaster(content, size: CGSize(width: 14400, height: 14400))
        XCTAssertLessThanOrEqual(r.width * r.height, 4_100_000)
        let normal = try StampRenderer.renderRaster(content, size: PDFSigner.stampSize)
        XCTAssertEqual(normal.width, 784, "ordinary stamps keep 4x")
    }

    func testDrawingIntoAnEmptyBoxFinishes() {
        let ctx = CGContext(data: nil, width: 4, height: 4, bitsPerComponent: 8, bytesPerRow: 16, space: CGColorSpaceCreateDeviceRGB(),
                            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        StampRenderer.draw(content, size: CGSize(width: -5, height: 0), in: ctx)
        StampRenderer.draw(content, size: CGSize(width: 10, height: CGFloat.nan), in: ctx)
    }

    func testSignerRefusesAnImpossibleBox() throws {
        let (manager, signer) = try Fixture.signer()
        defer { manager.shutdown() }
        var o = PDFSignOptions(reason: "", location: "", rect: CGRect(x: 0, y: 0, width: CGFloat.infinity, height: 56), stamp: content)
        o.signingDate = Date()
        XCTAssertThrowsError(try PDFSigner.sign(Fixture.simplePDF(), signer: signer, chain: [], options: o))
    }
}

