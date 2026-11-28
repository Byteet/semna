import Foundation

/// A version such as 1.2.3, compared number by number. A pre-release (1.2.0-beta.1) sorts before its release.
public struct SemanticVersion: Comparable, Sendable, CustomStringConvertible {
    public let numbers: [Int]
    public let preRelease: String?

    public init?(_ text: String) {
        var s = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if s.hasPrefix("v") || s.hasPrefix("V") { s.removeFirst() }
        // Build metadata (+abc) never changes the order.
        if let plus = s.firstIndex(of: "+") { s = String(s[..<plus]) }
        var pre: String?
        if let dash = s.firstIndex(of: "-") {
            pre = String(s[s.index(after: dash)...])
            s = String(s[..<dash])
            if pre?.isEmpty == true { return nil }
        }
        let parts = s.split(separator: ".", omittingEmptySubsequences: false)
        guard !parts.isEmpty, parts.count <= 4 else { return nil }
        var numbers: [Int] = []
        for p in parts {
            guard !p.isEmpty, p.allSatisfy(\.isASCII), let n = Int(p), n >= 0 else { return nil }
            numbers.append(n)
        }
        self.numbers = numbers
        self.preRelease = pre
    }

    public var description: String { numbers.map(String.init).joined(separator: ".") + (preRelease.map { "-\($0)" } ?? "") }

    /// "1.1" for 1.1.0, "1.1.2" for 1.1.2: how the app names a version to people.
    public var short: String {
        var n = numbers
        while n.count > 2, n.last == 0 { n.removeLast() }
        return n.map(String.init).joined(separator: ".") + (preRelease.map { "-\($0)" } ?? "")
    }

    public static func == (a: SemanticVersion, b: SemanticVersion) -> Bool { !(a < b) && !(b < a) }

    public static func < (a: SemanticVersion, b: SemanticVersion) -> Bool {
        for i in 0..<max(a.numbers.count, b.numbers.count) {
            let x = i < a.numbers.count ? a.numbers[i] : 0, y = i < b.numbers.count ? b.numbers[i] : 0
            if x != y { return x < y }
        }
        switch (a.preRelease, b.preRelease) {
        case (nil, nil), (nil, _?): return false
        case (_?, nil): return true
        case (let p?, let q?): return comparePreRelease(p, q)
        }
    }

    /// SemVer's rule: dot-separated identifiers, numeric ones compared as numbers and before text ones.
    private static func comparePreRelease(_ p: String, _ q: String) -> Bool {
        let a = p.split(separator: "."), b = q.split(separator: ".")
        for i in 0..<min(a.count, b.count) where a[i] != b[i] {
            switch (Int(a[i]), Int(b[i])) {
            case (let x?, let y?): return x < y
            case (_?, nil): return true
            case (nil, _?): return false
            default: return a[i] < b[i]
            }
        }
        return a.count < b.count
    }
}

/// What https://semna.md/latest.json says. Every field may be null, which is what the site serves before the
/// first public release. The site builds it from website/src/config/release.ts.
///
///     {"version":"1.1.0","url":"https://semna.md/#download","notes":{"en":"…","ro":"…","ru":"…"},
///      "minimumSystem":"15.0","sha256":"…"}
public struct LatestRelease: Decodable, Equatable, Sendable {
    public let version: String?
    public let url: String?
    public let notes: [String: String]?
    public let minimumSystem: String?
    public let sha256: String?

    public init(version: String?, url: String?, notes: [String: String]? = nil, minimumSystem: String? = nil, sha256: String? = nil) {
        self.version = version; self.url = url; self.notes = notes; self.minimumSystem = minimumSystem; self.sha256 = sha256
    }

    public var semanticVersion: SemanticVersion? { version.flatMap(SemanticVersion.init) }

    /// The page that offers the download. Only https is ever opened, and only on semna.md or GitHub, so a broken or
    /// tampered file cannot send people anywhere else.
    public var downloadURL: URL? {
        guard let url, let u = URL(string: url), u.scheme?.lowercased() == "https", let host = u.host?.lowercased() else { return nil }
        let allowed = host == "semna.md" || host.hasSuffix(".semna.md") || host == "github.com"
        return allowed ? u : nil
    }

    /// The release needs a newer macOS than `system`.
    public func needsNewerSystem(than system: OperatingSystemVersion) -> Bool {
        guard let needed = minimumSystem.flatMap(SemanticVersion.init) else { return false }
        let mine = SemanticVersion("\(system.majorVersion).\(system.minorVersion).\(system.patchVersion)")!
        return mine < needed
    }

    /// Notes in `language` (en, ro, ru), falling back to English.
    public func notes(in language: String) -> String? {
        let text = notes?[language] ?? notes?["en"]
        return text?.isEmpty == false ? text : nil
    }
}

/// Asks semna.md for the newest version. It sends a plain GET with no identifiers, cookies or query: the only thing
/// semna.md learns is that some copy of Semna asked, which any web request reveals anyway.
public enum UpdateCheck {
    public static let feed = URL(string: "https://semna.md/latest.json")!
    /// The automatic check runs at most this often.
    public static let interval: TimeInterval = 24 * 60 * 60

    public enum Outcome: Equatable, Sendable {
        /// A newer version than the running one.
        case available(LatestRelease, SemanticVersion)
        /// The running version is the newest, or newer (a development build), or nothing is released yet.
        case upToDate
    }

    /// Reads and compares, without any network access, so it can be tested.
    public static func evaluate(_ data: Data, current: String) throws -> Outcome {
        let release = try JSONDecoder().decode(LatestRelease.self, from: data)
        guard let latest = release.semanticVersion, release.downloadURL != nil else { return .upToDate }
        guard let mine = SemanticVersion(current) else { return .upToDate }
        return mine < latest ? .available(release, latest) : .upToDate
    }

    /// One request through NetFetch, which follows the proxy set in Semna or the system's. Blocking: call it off
    /// the main thread. Throws on any network problem, which callers ignore for the automatic check. The raw file
    /// is returned so the app can keep the last answer and judge it again with `evaluate` after an update.
    public static func fetch(from url: URL = feed) throws -> Data {
        let reply = try NetFetch.send(method: "GET", url: url, headers: ["Accept": "application/json"], timeout: 15, limit: 64 << 10)
        guard reply.status == 200 else { throw NetFetch.Failure.invalid("HTTP \(reply.status)") }
        return reply.body
    }

    /// Whether the automatic check is due, given when it last ran.
    public static func isDue(lastCheck: Date?, now: Date = Date()) -> Bool {
        guard let lastCheck else { return true }
        // A clock set back must not stop checks for days.
        return now.timeIntervalSince(lastCheck) >= interval || lastCheck > now.addingTimeInterval(60)
    }
}
