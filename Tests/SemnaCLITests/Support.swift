import CoreGraphics
import Foundation
import XCTest
@testable import SemnaCLIKit
import SemnaCore

/// Paths, a disposable test PKI for the mock token, and a way to run the built `semna-cli`.
enum CLIFixture {
    static let repo = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

    /// The folder holding this test bundle, which is also where SwiftPM puts semna-cli and libMockToken.dylib.
    static let products: URL = {
        for b in Bundle.allBundles where b.bundlePath.hasSuffix(".xctest") {
            return b.bundleURL.deletingLastPathComponent()
        }
        return repo.appendingPathComponent(".build/debug")
    }()

    static func product(_ name: String) -> String {
        let candidates = [products.appendingPathComponent(name).path] + [".build/debug", ".build/arm64-apple-macosx/debug", ".build/x86_64-apple-macosx/debug", ".build/out/Products/Debug"]
            .map { repo.appendingPathComponent($0).appendingPathComponent(name).path }
        guard let hit = candidates.first(where: { FileManager.default.fileExists(atPath: $0) }) else {
            fatalError("\(name) is missing. Run scripts/test.sh, which builds the semna-cli and MockToken products first.")
        }
        return hit
    }

    static var binary: String { product("semna-cli") }
    static var mockDriver: String { product("libMockToken.dylib") }

    static let work: URL = {
        let u = repo.appendingPathComponent("interop/work/cli")
        try? FileManager.default.createDirectory(at: u, withIntermediateDirectories: true)
        return u
    }()

    /// A fresh, empty folder for one test.
    static func folder(_ name: String = #function) -> URL {
        let safe = name.filter { $0.isLetter || $0.isNumber }
        let u = work.appendingPathComponent("\(safe)-\(UUID().uuidString.prefix(8))")
        try! FileManager.default.createDirectory(at: u, withIntermediateDirectories: true)
        return u
    }

    @discardableResult
    static func shell(_ args: [String], in dir: URL) throws -> String {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/usr/bin/env")
        p.arguments = args
        p.currentDirectoryURL = dir
        p.environment = ["PATH": "/opt/homebrew/bin:/usr/bin:/bin"]
        let out = Pipe()
        p.standardOutput = out
        p.standardError = out
        try p.run()
        let data = out.fileHandleForReading.readDataToEndOfFile()
        p.waitUntilExit()
        let text = String(decoding: data, as: UTF8.self)
        guard p.terminationStatus == 0 else { throw CLIError.usage("\(args.joined(separator: " ")) failed: \(text)") }
        return text
    }

    /// Test CA and a leaf the mock token signs with.
    static let pki: (dir: URL, leaf: Certificate, ca: URL) = {
        let d = work.appendingPathComponent("pki")
        let fm = FileManager.default
        if !fm.fileExists(atPath: d.appendingPathComponent("key.der").path) {
            try! fm.createDirectory(at: d, withIntermediateDirectories: true)
            try! """
            [leaf]
            keyUsage=critical,digitalSignature,nonRepudiation,keyEncipherment
            subjectKeyIdentifier=hash
            authorityKeyIdentifier=keyid
            [ca]
            basicConstraints=critical,CA:true
            keyUsage=critical,keyCertSign,cRLSign
            subjectKeyIdentifier=hash
            """.write(to: d.appendingPathComponent("ext.cnf"), atomically: true, encoding: .utf8)
            try! shell(["openssl", "genrsa", "-out", "ca.key", "2048"], in: d)
            try! shell(["openssl", "req", "-new", "-key", "ca.key", "-out", "ca.csr", "-subj", "/C=MD/O=Semna CLI Tests/CN=Semna CLI Test Root"], in: d)
            try! shell(["openssl", "x509", "-req", "-in", "ca.csr", "-signkey", "ca.key", "-out", "ca.pem", "-days", "3650", "-extfile", "ext.cnf", "-extensions", "ca"], in: d)
            try! shell(["openssl", "genrsa", "-out", "leaf.key", "2048"], in: d)
            try! shell(["openssl", "req", "-new", "-utf8", "-key", "leaf.key", "-out", "leaf.csr", "-subj", "/C=MD/O=Test SRL/CN=Ion Popescu/serialNumber=2002002002002"], in: d)
            try! shell(["openssl", "x509", "-req", "-in", "leaf.csr", "-CA", "ca.pem", "-CAkey", "ca.key", "-CAcreateserial", "-out", "leaf.pem", "-days", "825", "-sha256", "-extfile", "ext.cnf", "-extensions", "leaf"], in: d)
            try! shell(["openssl", "x509", "-in", "leaf.pem", "-outform", "DER", "-out", "cert.der"], in: d)
            try! shell(["openssl", "x509", "-in", "ca.pem", "-outform", "DER", "-out", "ca.der"], in: d)
            try! shell(["openssl", "rsa", "-in", "leaf.key", "-traditional", "-outform", "DER", "-out", "key.der"], in: d)
        }
        let leaf = try! Certificate(der: Data(contentsOf: d.appendingPathComponent("cert.der")))
        return (d, leaf, d.appendingPathComponent("ca.der"))
    }()

    static var leafSHA: String { pki.leaf.sha256.hex }

    /// Options every token command in the tests uses: only the mock driver, and the test root trusted.
    static var tokenArgs: [String] { ["--driver", mockDriver, "--no-app-settings"] }

    struct Run {
        let status: Int32
        let stdout: String
        let stderr: String
        var json: [String: Any] { (JSON.parse(stdout) as? [String: Any]) ?? [:] }
    }

    /// Runs semna-cli with `stdin` piped in and the mock token configured.
    static func run(_ args: [String], stdin: String? = nil) throws -> Run {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: binary)
        p.arguments = args
        p.environment = ["MOCK_TOKEN_DIR": pki.dir.path, "PATH": "/usr/bin:/bin"]
        let input = Pipe(), out = Pipe(), err = Pipe()
        p.standardInput = input
        p.standardOutput = out
        p.standardError = err
        try p.run()
        if let stdin { input.fileHandleForWriting.write(Data(stdin.utf8)) }
        try input.fileHandleForWriting.close()
        let o = out.fileHandleForReading.readDataToEndOfFile()
        let e = err.fileHandleForReading.readDataToEndOfFile()
        p.waitUntilExit()
        return Run(status: p.terminationStatus, stdout: String(decoding: o, as: UTF8.self), stderr: String(decoding: e, as: UTF8.self))
    }

    /// A small PDF written by CoreGraphics.
    static func pdf(pages: Int = 1) -> Data {
        let out = NSMutableData()
        var box = CGRect(x: 0, y: 0, width: 595, height: 842)
        let ctx = CGContext(consumer: CGDataConsumer(data: out as CFMutableData)!, mediaBox: &box, nil)!
        for i in 0..<pages {
            ctx.beginPDFPage(nil)
            ctx.setFillColor(CGColor(srgbRed: 0.1, green: 0.4, blue: 0.3, alpha: 1))
            ctx.fill(CGRect(x: 72, y: 700 - CGFloat(i * 40), width: 300, height: 30))
            ctx.endPDFPage()
        }
        ctx.closePDF()
        return out as Data
    }

    /// An in-process context on the mock token, for driving the MCP server without a subprocess.
    static func context() -> Context {
        setenv("MOCK_TOKEN_DIR", pki.dir.path, 1)
        return Context(settings: AppSettings(), explicitDrivers: [mockDriver], extraAnchors: [try! CertificateFile.read(pki.ca)])
    }
}
