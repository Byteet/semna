import Darwin
import Foundation
import XCTest
@testable import SemnaCLIKit

final class RootTests: XCTestCase {
    var base: URL!
    var shared: URL!
    var outside: URL!
    var roots: RootSet!

    override func setUpWithError() throws {
        base = CLIFixture.folder()
        shared = base.appendingPathComponent("shared")
        outside = base.appendingPathComponent("outside")
        let fm = FileManager.default
        try fm.createDirectory(at: shared.appendingPathComponent("sub"), withIntermediateDirectories: true)
        try fm.createDirectory(at: outside, withIntermediateDirectories: true)
        try Data("inside".utf8).write(to: shared.appendingPathComponent("a.txt"))
        try Data("nested".utf8).write(to: shared.appendingPathComponent("sub/b.txt"))
        try Data("secret".utf8).write(to: outside.appendingPathComponent("secret.txt"))
        try fm.createSymbolicLink(at: shared.appendingPathComponent("escape.txt"), withDestinationURL: outside.appendingPathComponent("secret.txt"))
        try fm.createSymbolicLink(at: shared.appendingPathComponent("escape-dir"), withDestinationURL: outside)
        try fm.createSymbolicLink(at: shared.appendingPathComponent("alias.txt"), withDestinationURL: shared.appendingPathComponent("sub/b.txt"))
        roots = try RootSet(specs: ["docs=\(shared.path)"], maxFileSize: 1 << 20)
    }

    private func kind(_ body: () throws -> Any) -> String? {
        do { _ = try body(); return nil } catch let e as ToolError { return e.kind } catch { return "other" }
    }

    func testReadsFilesInsideTheRoot() throws {
        XCTAssertEqual(try roots.read(root: "docs", path: "a.txt").data, Data("inside".utf8))
        XCTAssertEqual(try roots.read(root: "docs", path: "sub/b.txt").data, Data("nested".utf8))
        XCTAssertEqual(try roots.read(root: "docs", path: "./sub//b.txt").data, Data("nested".utf8))
        XCTAssertEqual(try roots.read(root: "docs", path: "alias.txt").data, Data("nested".utf8), "a link that stays inside is fine")
    }

    func testRefusesPathsThatLeaveTheRoot() {
        XCTAssertEqual(kind { try self.roots.read(root: "docs", path: "../outside/secret.txt") }, "bad_path")
        XCTAssertEqual(kind { try self.roots.read(root: "docs", path: "sub/../../outside/secret.txt") }, "bad_path")
        XCTAssertEqual(kind { try self.roots.read(root: "docs", path: self.outside.appendingPathComponent("secret.txt").path) }, "bad_path")
        XCTAssertEqual(kind { try self.roots.read(root: "docs", path: "~/secret.txt") }, "bad_path")
        XCTAssertEqual(kind { try self.roots.read(root: "docs", path: "escape.txt") }, "outside_root")
        XCTAssertEqual(kind { try self.roots.read(root: "docs", path: "escape-dir/secret.txt") }, "outside_root")
        XCTAssertEqual(kind { try self.roots.read(root: "docs", path: "") }, "bad_path")
        XCTAssertEqual(kind { try self.roots.read(root: "docs", path: "a\0.txt") }, "bad_path")
        XCTAssertEqual(kind { try self.roots.read(root: "other", path: "a.txt") }, "unknown_root")
        XCTAssertEqual(kind { try self.roots.read(root: "docs", path: "missing.txt") }, "not_found")
    }

    func testRefusesSpecialFilesFoldersHardLinksAndLargeFiles() throws {
        XCTAssertEqual(kind { try self.roots.read(root: "docs", path: "sub") }, "not_a_file")
        let fifo = shared.appendingPathComponent("pipe")
        XCTAssertEqual(mkfifo(fifo.path, 0o600), 0)
        XCTAssertEqual(kind { try self.roots.read(root: "docs", path: "pipe") }, "not_a_file")
        try FileManager.default.linkItem(at: outside.appendingPathComponent("secret.txt"), to: shared.appendingPathComponent("hard.txt"))
        XCTAssertEqual(kind { try self.roots.read(root: "docs", path: "hard.txt") }, "hard_link")
        try Data(count: (1 << 20) + 1).write(to: shared.appendingPathComponent("big.bin"))
        XCTAssertEqual(kind { try self.roots.read(root: "docs", path: "big.bin") }, "too_large")
    }

    func testRootSpecsAreChecked() throws {
        XCTAssertThrowsError(try RootSet(specs: ["docs"]))
        XCTAssertThrowsError(try RootSet(specs: ["docs=relative/path"]))
        XCTAssertThrowsError(try RootSet(specs: ["docs=/nonexistent/folder"]))
        XCTAssertThrowsError(try RootSet(specs: ["docs=\(shared.appendingPathComponent("a.txt").path)"]), "a file is not a root")
        XCTAssertThrowsError(try RootSet(specs: ["docs=/"]), "the whole disk is never shared")
        XCTAssertThrowsError(try RootSet(specs: ["docs=\(shared.path)", "docs=\(outside.path)"]), "duplicate name")
        for bad in ["", "-x", "a b", "a/b", "ș", String(repeating: "a", count: 65)] {
            XCTAssertThrowsError(try RootSet(specs: ["\(bad)=\(shared.path)"]), bad)
        }
        // A root given through a link is stored as its real path.
        let link = base.appendingPathComponent("link-to-shared")
        try FileManager.default.createSymbolicLink(at: link, withDestinationURL: shared)
        let r = try RootSet(specs: ["l=\(link.path)"])
        XCTAssertEqual(r.roots[0].path, RootSet.realPath(shared.path))
        XCTAssertEqual(try r.read(root: "l", path: "a.txt").data, Data("inside".utf8))
    }

    func testSiblingNamesCannotClimb() {
        XCTAssertEqual(RootSet.sibling(of: "sub/x.p7s", named: "x"), "sub/x")
        XCTAssertEqual(RootSet.sibling(of: "x.p7s", named: "x"), "x")
        XCTAssertNil(RootSet.sibling(of: "sub/x.p7s", named: ".."))
        XCTAssertNil(RootSet.sibling(of: "sub/x.p7s", named: "a/b"))
        XCTAssertNil(RootSet.sibling(of: "sub/x.p7s", named: ""))
    }
}

final class UnattendedConfigTests: XCTestCase {
    let sha = String(repeating: "ab", count: 32)

    func private0700() throws -> URL {
        let d = CLIFixture.folder()
        XCTAssertEqual(chmod(d.path, 0o700), 0)
        return d
    }

    func testOffUnlessEverySettingIsGiven() throws {
        XCTAssertNil(try UnattendedConfig.parse(allow: false, certificate: nil, outputDir: nil, pinSource: nil))
        let dir = try private0700().path
        let partial: [(Bool, String?, String?, String?)] = [
            (true, nil, nil, nil), (false, sha, dir, "keychain:s:a"), (true, sha, dir, nil), (true, nil, dir, "keychain:s:a"), (true, sha, nil, "keychain:s:a"),
        ]
        for p in partial {
            XCTAssertThrowsError(try UnattendedConfig.parse(allow: p.0, certificate: p.1, outputDir: p.2, pinSource: p.3))
        }
        let c = try UnattendedConfig.parse(allow: true, certificate: sha.uppercased(), outputDir: dir, pinSource: "keychain:semna:token:1")
        XCTAssertEqual(c?.certificateSHA256, sha)
        XCTAssertEqual(c?.keychainService, "semna")
        XCTAssertEqual(c?.keychainAccount, "token:1")
    }

    func testCertificateHashMustBeExact() throws {
        let dir = try private0700().path
        for bad in ["abcd", sha + "0", String(sha.dropLast()) + "g"] {
            XCTAssertThrowsError(try UnattendedConfig.parse(allow: true, certificate: bad, outputDir: dir, pinSource: "keychain:s:a"), bad)
        }
    }

    func testOutputFolderMustBePrivateAndReal() throws {
        let open = CLIFixture.folder()
        chmod(open.path, 0o755)
        XCTAssertThrowsError(try UnattendedConfig.checkOutputDir(open.path))
        let ok = try private0700()
        XCTAssertNoThrow(try UnattendedConfig.checkOutputDir(ok.path))
        let link = CLIFixture.folder().appendingPathComponent("link")
        try FileManager.default.createSymbolicLink(at: link, withDestinationURL: ok)
        XCTAssertThrowsError(try UnattendedConfig.checkOutputDir(link.path), "a link to a folder is refused")
        XCTAssertThrowsError(try UnattendedConfig.checkOutputDir("relative"))
        XCTAssertThrowsError(try UnattendedConfig.checkOutputDir("/nonexistent/folder"))
        XCTAssertThrowsError(try UnattendedConfig.checkOutputDir("/tmp"), "not owned by the user, or not 0700")
    }

    func testOnlyTheKeychainIsAPINSource() {
        for bad in ["env:SEMNA_PIN", "file:/tmp/pin", "keychain:", "keychain:svc", "keychain::acct", "keychain:svc:", "1234"] {
            XCTAssertThrowsError(try UnattendedConfig.parsePinSource(bad), bad)
        }
    }
}
