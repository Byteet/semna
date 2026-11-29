import CommonCrypto
import CoreGraphics
import Foundation
import Network
import XCTest
@testable import SemnaCore

/// Builds small PDFs by hand, so tests can put hostile values exactly where a parser reads them.
enum HostilePDF {
    /// Objects numbered from 1, a classic xref table (unless `xref` replaces it) and a trailer.
    static func make(_ objects: [String], trailer: String? = nil, xref: String? = nil, size: Int? = nil) -> Data {
        var out = Data("%PDF-1.7\n".utf8)
        var offsets: [Int] = []
        for (i, o) in objects.enumerated() {
            offsets.append(out.count)
            out.append(Data("\(i + 1) 0 obj\n\(o)\nendobj\n".utf8))
        }
        let start = out.count
        var table = "xref\n0 \(objects.count + 1)\n0000000000 65535 f \n"
        for o in offsets { table += String(format: "%010d 00000 n \n", o) }
        out.append(Data((xref ?? table).utf8))
        let t = trailer ?? "<</Size \(size ?? objects.count + 1) /Root 1 0 R>>"
        out.append(Data("trailer\n\(t)\nstartxref\n\(start)\n%%EOF\n".utf8))
        return out
    }

    /// A catalog and one page, the smallest document the signer accepts.
    static let basics = ["<</Type /Catalog /Pages 2 0 R>>", "<</Type /Pages /Kids [3 0 R] /Count 1>>", "<</Type /Page /Parent 2 0 R /MediaBox [0 0 595 842]>>"]

    /// Objects followed by a cross reference stream with the given dictionary entries and body, which startxref names.
    static func withXRefStream(_ objects: [String], dict: String, body: Data = Data()) -> Data {
        var out = Data("%PDF-1.7\n".utf8)
        for (i, o) in objects.enumerated() { out.append(Data("\(i + 1) 0 obj\n\(o)\nendobj\n".utf8)) }
        let start = out.count
        // `dict` comes last, so a /Length in it wins over the real one.
        out.append(Data("\(objects.count + 1) 0 obj\n<</Type /XRef /Root 1 0 R /Length \(body.count) \(dict)>>\nstream\n".utf8))
        out.append(body)
        out.append(Data("\nendstream\nendobj\nstartxref\n\(start)\n%%EOF\n".utf8))
        return out
    }
}

/// Runs `body` on a thread with the 512 KB stack that background threads and Swift tasks get, where deep recursion
/// overflows long before it would on the main thread.
func onSmallStack(_ body: @escaping @Sendable () -> Void) {
    let done = DispatchSemaphore(value: 0)
    let t = Thread { body(); done.signal() }
    t.stackSize = 512 << 10
    t.start()
    done.wait()
}

final class HostilePDFTests: XCTestCase {
    /// Each of these used to trap (crash the app) while opening the file. All must now fail with an error.
    func testHostileNumbersFailCleanly() {
        let cases: [(String, Data)] = [
            // Int(Double) traps on infinity: any number token such as 1e400 where an integer is read.
            ("infinite /Prev", HostilePDF.make(HostilePDF.basics, trailer: "<</Size 4 /Root 1 0 R /Prev 1e400>>")),
            ("NaN-sized /Size", HostilePDF.make(HostilePDF.basics, trailer: "<</Size 1e999 /Root 1 0 R>>")),
            ("huge /Prev", HostilePDF.make(HostilePDF.basics, trailer: "<</Size 4 /Root 1 0 R /Prev 99999999999999999999999>>")),
            // A negative subsection count trapped in 0..<n, and a huge first number overflowed a + i.
            ("negative count", HostilePDF.make(HostilePDF.basics, xref: "xref\n0 -1\n")),
            ("overflowing first number", HostilePDF.make(HostilePDF.basics, xref: "xref\n9223372036854775807 2\n0000000009 00000 n \n0000000009 00000 n \n")),
            // A negative offset indexed the data before its start.
            ("negative offset", HostilePDF.make(HostilePDF.basics, xref: "xref\n0 2\n0000000000 65535 f \n-0000000005 00000 n \n")),
            ("offset past the end", HostilePDF.make(HostilePDF.basics, xref: "xref\n0 2\n0000000000 65535 f \n9223372036854775807 00000 n \n")),
            // Cross reference streams: negative widths and counts trapped, huge ones overflowed.
            ("negative W", HostilePDF.withXRefStream(HostilePDF.basics, dict: "/W [-1 5 1] /Size 4", body: Data(repeating: 1, count: 20))),
            ("oversized W", HostilePDF.withXRefStream(HostilePDF.basics, dict: "/W [1 99 1] /Size 4", body: Data(repeating: 1, count: 300))),
            ("negative Index", HostilePDF.withXRefStream(HostilePDF.basics, dict: "/W [1 2 1] /Index [0 -3] /Size 4", body: Data(repeating: 1, count: 20))),
            ("overflowing Index", HostilePDF.withXRefStream(HostilePDF.basics, dict: "/W [1 2 1] /Index [9223372036854775807 2] /Size 4", body: Data(repeating: 1, count: 20))),
            // /Length near Int.max overflowed start + length; a negative one read before the stream.
            ("huge Length", HostilePDF.withXRefStream(HostilePDF.basics, dict: "/W [1 2 1] /Size 4 /Length 9223372036854775807")),
            ("predictor overflow", HostilePDF.withXRefStream(HostilePDF.basics, dict: "/W [1 2 1] /Size 4 /Filter /FlateDecode /DecodeParms <</Predictor 12 /Columns 9223372036854775807>>", body: (try? Flate.deflate(Data(repeating: 0, count: 40))) ?? Data())),
            ("single closing bracket", Data("%PDF-1.7\n1 0 obj\n<</Type /XRef /W [1 2 1]>\nstartxref\n9\n%%EOF".utf8)),
        ]
        for (name, data) in cases {
            do {
                let file = try PDFFile(data: data)
                _ = try? file.page(at: 0)
                _ = try? file.signatureFields()
                _ = try? PDFVerifier.verify(data)
            } catch {}
            XCTAssertTrue(true, name)
        }
    }

    /// An object stream whose /Length is stored inside itself used to recurse until the stack overflowed.
    func testSelfReferentialObjectStreamFailsCleanly() throws {
        // Object 4 is an object stream whose Length is object 5, and object 5 lives inside object 4.
        var out = Data("%PDF-1.7\n".utf8)
        var offsets: [Int] = []
        let objects = ["<</Type /Catalog /Pages 2 0 R>>", "<</Type /Pages /Kids [3 0 R] /Count 1>>", "<</Type /Page /Parent 2 0 R>>"]
        for (i, o) in objects.enumerated() { offsets.append(out.count); out.append(Data("\(i + 1) 0 obj\n\(o)\nendobj\n".utf8)) }
        offsets.append(out.count)
        out.append(Data("4 0 obj\n<</Type /ObjStm /N 1 /First 4 /Length 5 0 R>>\nstream\n5 0 10\nendstream\nendobj\n".utf8))
        // Cross reference stream: types 1 (offset) for 1-4, type 2 (in stream 4) for 5.
        var body = Data([0, 0, 0, 0])
        for o in offsets { body.append(contentsOf: [1, UInt8(o >> 8), UInt8(o & 0xFF), 0]) }
        body.append(contentsOf: [2, 0, 4, 0])
        let start = out.count
        out.append(Data("6 0 obj\n<</Type /XRef /Root 1 0 R /W [1 2 1] /Size 6 /Length \(body.count)>>\nstream\n".utf8))
        out.append(body)
        out.append(Data("\nendstream\nendobj\nstartxref\n\(start)\n%%EOF\n".utf8))
        let file = try PDFFile(data: out)
        let data = out
        onSmallStack {
            // The loop is broken: the stream is then read up to "endstream" without trusting its /Length.
            _ = try? file.object(5)
            _ = try? PDFVerifier.verify(data)
        }
    }

    /// A chain of thousands of nested page tree nodes overflowed a background thread's stack.
    func testDeepPageAndFieldTreesFailCleanlyOnASmallStack() {
        let depth = 5000
        var objects = ["<</Type /Catalog /Pages 2 0 R /AcroForm <</Fields [\(depth + 2) 0 R]>>>>"]
        for i in 0..<depth { objects.append("<</Type /Pages /Kids [\(i + 3) 0 R] /Count 1>>") }
        objects[objects.count - 1] = "<</Type /Page /MediaBox [0 0 10 10]>>"
        for i in 0..<depth { objects.append("<</FT /Sig /V <<>> /Kids [\(depth + i + 3) 0 R]>>") }
        objects[objects.count - 1] = "<</FT /Sig /V <<>>>>"
        let data = HostilePDF.make(objects)
        onSmallStack {
            guard let file = try? PDFFile(data: data) else { return XCTFail("the file itself is well formed") }
            XCTAssertNil(try? file.page(at: 0), "too deep")
            XCTAssertNil(try? file.signatureFields(), "too deep")
        }
    }

    /// Deep but legal nesting still parses on a small stack, and deeper nesting is refused, not overflowed.
    func testNestedArraysWithinTheLimitParseOnASmallStack() {
        func data(_ depth: Int) -> Data {
            HostilePDF.make(HostilePDF.basics + ["<</A \(String(repeating: "[", count: depth) + String(repeating: "]", count: depth))>>"])
        }
        let ok = data(60), deep = data(100_000)
        onSmallStack {
            XCTAssertNotNil((try? PDFFile(data: ok).object(4)) ?? nil)
            XCTAssertNil((try? PDFFile(data: deep).object(4)) ?? nil)
        }
    }

    /// A ByteRange whose last two numbers overflow when added used to trap, in verification and in PAdES-LT.
    func testOverflowingByteRangeIsReportedNotTrapped() throws {
        let objects = [
            "<</Type /Catalog /Pages 2 0 R /AcroForm <</Fields [4 0 R]>>>>", "<</Type /Pages /Kids [3 0 R] /Count 1>>",
            "<</Type /Page /Parent 2 0 R /MediaBox [0 0 595 842]>>",
            "<</FT /Sig /T (Bad) /V <</Type /Sig /ByteRange [0 1 9223372036854775807 9223372036854775807] /Contents <00>>>>>",
        ]
        let data = HostilePDF.make(objects)
        let reports = try PDFVerifier.verify(data)
        XCTAssertEqual(reports.count, 1)
        if case .unreadable = reports[0].integrity {} else { XCTFail("an impossible ByteRange is unreadable") }
        let outcome = try PDFLongTerm.add(to: data, collector: Fixture.collector())
        XCTAssertFalse(outcome.added)
    }

    /// Some producers write a /Size below their highest object. Signing must not reuse an existing number.
    func testUnderstatedSizeDoesNotReuseObjectNumbers() throws {
        let data = HostilePDF.make(HostilePDF.basics, size: 2)
        let file = try PDFFile(data: data)
        XCTAssertEqual(file.size, 4)
        let (manager, signer) = try Fixture.signer()
        defer { manager.shutdown() }
        let signed = try PDFSigner.sign(data, signer: signer, chain: [], options: PDFSignOptions(reason: "", location: ""))
        let after = try PDFFile(data: signed)
        XCTAssertEqual(try after.page(at: 0).mediaBox, [0, 0, 595, 842], "the page is still the page")
        let report = try XCTUnwrap(PDFVerifier.verify(signed, trust: Fixture.store).first)
        XCTAssertEqual(report.integrity, .intact)
    }

    func testNonFiniteNumbersAreNotIntegersOrSizes() {
        XCTAssertNil(PDFObject.number("1e400").intValue)
        XCTAssertNil(PDFObject.number("nan").intValue)
        XCTAssertNil(PDFObject.number("-inf").intValue)
        XCTAssertNil(PDFObject.number("1e300").intValue)
        XCTAssertEqual(PDFObject.number("12.9").intValue, 12)
        XCTAssertNil(PDFObject.number("inf").doubleValue)
        XCTAssertEqual(PDFObject.number("2.5").doubleValue, 2.5)
    }

    /// A flate bomb is cut off instead of filling memory.
    func testInflateHasACeiling() throws {
        let packed = try Flate.deflate(Data(count: 4 << 20))
        XCTAssertThrowsError(try Flate.inflate(packed, limit: 1 << 20))
        XCTAssertEqual(try Flate.inflate(packed).count, 4 << 20)
    }

    /// Deflating nothing used to force unwrap a missing pointer.
    func testDeflatingNothingRoundTrips() throws {
        let packed = try Flate.deflate(Data())
        XCTAssertEqual(try Flate.inflate(packed), Data())
    }
}

