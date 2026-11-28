import Foundation

/// One signing event. Holds no document contents, no PIN and no key material.
public struct SignatureRecord: Codable, Identifiable, Hashable, Sendable {
    public let id: UUID
    public let date: Date
    public let documentName: String
    public let outputPath: String
    public let format: String
    public let algorithm: String
    public let timestamped: Bool
    public let signerName: String
    public let issuerName: String
    public let certificateFingerprint: String
    public let outputSHA256: String
    /// The website a browser signature went back to. Such signatures are not saved on this Mac.
    public let origin: String?

    public init(date: Date = Date(), documentName: String, output: URL?, outputData: Data, format: String, algorithm: String, timestamped: Bool, certificate: Certificate, origin: String? = nil) {
        self.origin = origin
        id = UUID()
        self.date = date
        self.documentName = documentName
        outputPath = output?.path ?? ""
        self.format = format
        self.algorithm = algorithm
        self.timestamped = timestamped
        signerName = certificate.displayName
        issuerName = certificate.issuer.commonName ?? certificate.issuer.rfc2253
        certificateFingerprint = certificate.sha256.hex
        outputSHA256 = HashAlgorithm.sha256.hash(outputData).hex
    }

    public var outputURL: URL { URL(fileURLWithPath: outputPath) }

    public enum FileStatus: Hashable, Sendable { case unchanged, changed, missing }

    /// Compares the signed file on disk with what was written at signing time.
    public func currentStatus() -> FileStatus {
        guard let data = try? Data(contentsOf: outputURL, options: .mappedIfSafe) else { return .missing }
        return HashAlgorithm.sha256.hash(data).hex == outputSHA256 ? .unchanged : .changed
    }
}

/// The local signing log. A JSON file only this user can read, and never sent anywhere.
public final class SignatureHistory: @unchecked Sendable {
    public let url: URL
    private let lock = NSLock()
    private var items: [SignatureRecord] = []
    /// False while the log exists but couldn't be read (see `Unavailable`).
    private var loaded = false
    /// Records signed while the log couldn't be read, saved as soon as it can be.
    private var pending: [SignatureRecord] = []

    public static var defaultURL: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Semna/history.json")
    }

    public init(url: URL = SignatureHistory.defaultURL) {
        self.url = url
        load()
    }

    private static func encoder() -> JSONEncoder {
        let e = JSONEncoder()
        e.dateEncodingStrategy = .iso8601
        e.outputFormatting = [.prettyPrinted, .sortedKeys]
        return e
    }

    /// The log could not be read yet, for example because Semna was opened while the Mac was locked
    /// (the file is protected until the user unlocks). Until it can be read, nothing is written over it.
    public struct Unavailable: Error {}

    private func load() {
        let data: Data
        do {
            data = try Data(contentsOf: url)
        } catch {
            let missing = (error as NSError).domain == NSCocoaErrorDomain && (error as NSError).code == NSFileReadNoSuchFileError
            loaded = missing
            return
        }
        loaded = true
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        if let decoded = try? d.decode([SignatureRecord].self, from: data) {
            items = decoded
        } else {
            // Never overwrite a log we cannot read: set it aside so the records can still be recovered.
            let aside = url.deletingPathExtension().appendingPathExtension("unreadable-\(Int(Date().timeIntervalSince1970)).json")
            try? FileManager.default.moveItem(at: url, to: aside)
        }
    }

    /// Reads the log if an earlier read failed, then saves any records kept in memory meanwhile.
    /// Call with the lock held. Throws `Unavailable` while the file still can't be read.
    private func ensureLoaded() throws {
        guard !loaded else { return }
        load()
        guard loaded else { throw Unavailable() }
        if !pending.isEmpty {
            items.append(contentsOf: pending.filter { p in !items.contains { $0.id == p.id } })
            pending = []
            try persist()
        }
    }

    private func persist() throws {
        let fm = FileManager.default
        let dir = url.deletingLastPathComponent()
        try fm.createDirectory(at: dir, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        // Readable from the first unlock after startup, also while the screen is locked. The stricter
        // "complete" classes made the log unreadable whenever the Mac locked (e.g. Semna opened by the
        // token helper on a locked Mac). The log holds names and fingerprints, no secrets, and is 0600.
        try Self.encoder().encode(items).write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        try fm.setAttributes([.posixPermissions: 0o600], ofItemAtPath: url.path)
    }

    public var records: [SignatureRecord] {
        lock.lock(); defer { lock.unlock() }
        try? ensureLoaded()
        return (items + pending).sorted { $0.date > $1.date }
    }

    public func add(_ record: SignatureRecord) throws {
        lock.lock(); defer { lock.unlock() }
        do {
            try ensureLoaded()
        } catch is Unavailable {
            pending.append(record)
            throw Unavailable()
        }
        items.append(record)
        try persist()
    }

    public func remove(_ ids: Set<UUID>) throws {
        lock.lock(); defer { lock.unlock() }
        pending.removeAll { ids.contains($0.id) }
        try ensureLoaded()
        items.removeAll { ids.contains($0.id) }
        try persist()
    }

    public func clear() throws {
        lock.lock(); defer { lock.unlock() }
        pending = []
        try ensureLoaded()
        items = []
        try persist()
    }

    /// CSV for spreadsheets. Cells a spreadsheet would run as formulas are neutralised.
    public static func csv(_ records: [SignatureRecord], headers: [String], yes: String, no: String) -> String {
        func cell(_ s: String) -> String {
            var v = s
            if let f = v.first, "=+-@\t\r".contains(f) { v = "'" + v }
            return "\"" + v.replacingOccurrences(of: "\"", with: "\"\"") + "\""
        }
        let f = ISO8601DateFormatter()
        let rows = records.map { r in
            [f.string(from: r.date), r.documentName, r.outputPath, r.format, r.algorithm, r.timestamped ? yes : no, r.signerName, r.issuerName, r.certificateFingerprint, r.outputSHA256].map(cell).joined(separator: ",")
        }
        return ([headers.map(cell).joined(separator: ",")] + rows).joined(separator: "\r\n") + "\r\n"
    }
}
