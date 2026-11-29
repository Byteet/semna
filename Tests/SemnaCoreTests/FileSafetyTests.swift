import Darwin
import Foundation
import XCTest
@testable import SemnaCore

/// Saving never replaces a file, and reading beside a signature never blocks, balloons or leaves the folder.
final class FileSafetyTests: XCTestCase {
    private func folder() throws -> URL {
        let u = Fixture.work.appendingPathComponent("files-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: u, withIntermediateDirectories: true)
        return u
    }

    /// A file that appears between choosing a name and saving is left alone; the save takes the next number.
    func testNewFileNeverReplacesAFileThatAppearsMidWrite() throws {
        let dir = try folder()
        let name: (Int) -> String = { $0 == 1 ? "out.pdf" : "out-\($0).pdf" }
        let out = try NewFile.write(Data("mine".utf8), in: dir, name: name, beforeRename: { target in
            if target.lastPathComponent == "out.pdf" { try? Data("theirs".utf8).write(to: target) }
        })
        XCTAssertEqual(out.lastPathComponent, "out-2.pdf")
        XCTAssertEqual(try Data(contentsOf: dir.appendingPathComponent("out.pdf")), Data("theirs".utf8))
        XCTAssertEqual(try Data(contentsOf: out), Data("mine".utf8))
        let leftovers = try FileManager.default.contentsOfDirectory(atPath: dir.path).filter { $0.hasSuffix(".tmp") }
        XCTAssertEqual(leftovers, [], "no temporary file is left behind")
    }

    /// The same race through a batch: the old pick-a-name then .atomic write replaced the newcomer.
    func testBatchNeverReplacesAFileThatAppearsMidWrite() throws {
        let dir = try folder()
        let input = dir.appendingPathComponent("report.pdf")
        try Fixture.simplePDF().write(to: input)
        let (m, signer) = try Fixture.signer()
        defer { m.shutdown() }
        let results = try PDFBatch.sign(inputs: [input], folder: dir, signer: signer, chain: [], options: PDFSignOptions(reason: "", location: ""),
                                        timestamp: nil, progress: nil, beforeRename: { target in
            if target.lastPathComponent == "report-signed.pdf" { try? Data("someone else".utf8).write(to: target) }
        })
        XCTAssertEqual(results.first?.output?.lastPathComponent, "report-signed-2.pdf", "\(results)")
        XCTAssertEqual(try Data(contentsOf: dir.appendingPathComponent("report-signed.pdf")), Data("someone else".utf8))
        let written = try XCTUnwrap(results.first?.output)
        XCTAssertEqual(try PDFVerifier.verify(Data(contentsOf: written), trust: Fixture.store).first?.integrity, .intact)
    }

    /// A detached XAdES file for contract.txt, in a fresh folder.
    private func detachedSignature() throws -> (dir: URL, signature: URL) {
        let dir = try folder()
        let (m, signer) = try Fixture.signer()
        defer { m.shutdown() }
        let sig = try XAdES.sign(files: [XAdESFile(name: "contract.txt", data: Data("the deal".utf8))], packaging: .detached, signer: signer)
        let url = dir.appendingPathComponent("contract-signature.xml")
        try sig.write(to: url)
        return (dir, url)
    }

    private func verifiesIntact(_ signature: URL) throws -> Bool {
        let report = try XCTUnwrap(DocumentVerifier.verify(file: signature, trust: Fixture.store, checkRevocation: false).reports.first)
        return report.integrity == .intact
    }

    func testRegularSiblingsAndLinksInsideTheFolderAreRead() throws {
        let (dir, sig) = try detachedSignature()
        try Data("the deal".utf8).write(to: dir.appendingPathComponent("real.txt"))
        try FileManager.default.createSymbolicLink(atPath: dir.appendingPathComponent("contract.txt").path, withDestinationPath: "real.txt")
        XCTAssertTrue(try verifiesIntact(sig))
    }

    /// A FIFO under the referenced name used to block the Verify screen forever in Data(contentsOf:).
    func testAFIFOBesideTheSignatureDoesNotBlock() throws {
        let (dir, sig) = try detachedSignature()
        let fifo = dir.appendingPathComponent("contract.txt")
        XCTAssertEqual(mkfifo(fifo.path, 0o600), 0)
        // Another program holds the FIFO open for writing and never writes: a plain read waits forever.
        let writer = open(fifo.path, O_RDWR | O_NONBLOCK)
        XCTAssertGreaterThanOrEqual(writer, 0)
        let done = DispatchSemaphore(value: 0)
        let result = Box<SignatureReport.Integrity>()
        DispatchQueue.global().async {
            result.value = try? DocumentVerifier.verify(file: sig, trust: Fixture.store, checkRevocation: false).reports.first?.integrity
            done.signal()
        }
        let finished = done.wait(timeout: .now() + 5) == .success
        // Closing the writer unblocks a stuck reader, so the test process can carry on either way.
        close(writer)
        if !finished { _ = done.wait(timeout: .now() + 5) }
        XCTAssertTrue(finished, "verification blocked on a FIFO")
        if case .unreadable? = result.value {} else { XCTFail("a FIFO is reported as the missing file, not as changed content: \(String(describing: result.value))") }
    }

    /// A link out of the folder is refused even when it points at the right content.
    func testLinksLeavingTheFolderAreRefused() throws {
        let (dir, sig) = try detachedSignature()
        let outside = try folder().appendingPathComponent("elsewhere.txt")
        try Data("the deal".utf8).write(to: outside)
        try FileManager.default.createSymbolicLink(atPath: dir.appendingPathComponent("contract.txt").path, withDestinationPath: outside.path)
        XCTAssertFalse(try verifiesIntact(sig))
        let report = try XCTUnwrap(DocumentVerifier.verify(file: sig, trust: Fixture.store, checkRevocation: false).reports.first)
        if case .unreadable = report.integrity {} else { XCTFail("reported as missing, not as altered: \(report.integrity)") }
    }

    func testDevicesAndOversizedFilesAreRefused() throws {
        let (dir, sig) = try detachedSignature()
        try FileManager.default.createSymbolicLink(atPath: dir.appendingPathComponent("contract.txt").path, withDestinationPath: "/dev/zero")
        let report = try XCTUnwrap(DocumentVerifier.verify(file: sig, trust: Fixture.store, checkRevocation: false).reports.first)
        // Read as empty data before, which was reported as changed content ("altered") rather than a missing file.
        if case .unreadable = report.integrity {} else { XCTFail("a device is not the signed file: \(report.integrity)") }
        // A sparse file past the limit costs no disk space here, and used to be read into memory whole.
        try FileManager.default.removeItem(at: dir.appendingPathComponent("contract.txt"))
        let huge = dir.appendingPathComponent("contract.txt")
        XCTAssertTrue(FileManager.default.createFile(atPath: huge.path, contents: nil))
        let handle = try FileHandle(forWritingTo: huge)
        try handle.truncate(atOffset: UInt64(DocumentVerifier.maxSiblingSize) + 1)
        try handle.close()
        let oversized = try XCTUnwrap(DocumentVerifier.verify(file: sig, trust: Fixture.store, checkRevocation: false).reports.first)
        if case .unreadable = oversized.integrity {} else { XCTFail("an oversized sibling is not read: \(oversized.integrity)") }
        let big = dir.appendingPathComponent("big.bin")
        try Data(count: 64).write(to: big)
        XCTAssertNil(DocumentVerifier.readSibling(big, limit: 63))
        XCTAssertEqual(DocumentVerifier.readSibling(big, limit: 64)?.count, 64)
        XCTAssertEqual(DocumentVerifier.readSibling(dir, limit: 64), nil, "a folder is not a file")
    }

    /// The detached CAdES path (report.txt.p7s beside report.txt) has the same protection.
    func testDetachedCAdESSiblingFIFODoesNotBlock() throws {
        let dir = try folder()
        let (m, signer) = try Fixture.signer()
        defer { m.shutdown() }
        let p7s = try CAdES.sign(Data("x".utf8), packaging: .detached, signer: signer, chain: [])
        let sig = dir.appendingPathComponent("report.txt.p7s")
        try p7s.write(to: sig)
        let fifo = dir.appendingPathComponent("report.txt")
        XCTAssertEqual(mkfifo(fifo.path, 0o600), 0)
        let writer = open(fifo.path, O_RDWR | O_NONBLOCK)
        XCTAssertGreaterThanOrEqual(writer, 0)
        let done = DispatchSemaphore(value: 0)
        DispatchQueue.global().async {
            _ = try? DocumentVerifier.verify(file: sig, trust: Fixture.store, checkRevocation: false)
            done.signal()
        }
        let finished = done.wait(timeout: .now() + 5) == .success
        close(writer)
        if !finished { _ = done.wait(timeout: .now() + 5) }
        XCTAssertTrue(finished, "verification blocked on a FIFO")
    }
}
