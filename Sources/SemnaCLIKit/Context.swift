import Foundation
import SemnaCore

/// Settings shared with the Semna app. The tool reads the app's preferences so drivers, the timestamp
/// server and the default reason match what the person chose in Settings. It never writes them.
public struct AppSettings: Sendable {
    public static let bundleIdentifier = "app.semna.mac"

    public var driverFolder: String?
    public var extraDrivers: [String] = []
    public var timestampServer: String = Timestamp.defaultServer
    public var reason: String = "Digital signature"
    public var location: String = "Moldova"
    public var algorithmName: String?

    public init() {}

    public static func load() -> AppSettings {
        var s = AppSettings()
        guard let d = UserDefaults(suiteName: bundleIdentifier) else { return s }
        s.driverFolder = d.string(forKey: "driverFolder").flatMap { $0.isEmpty ? nil : $0 }
        s.extraDrivers = d.stringArray(forKey: "extraDrivers") ?? []
        if let tsa = d.string(forKey: "tsaServer"), !tsa.isEmpty { s.timestampServer = tsa }
        if let r = d.string(forKey: "defaultReason") { s.reason = r }
        if let l = d.string(forKey: "defaultLocation") { s.location = l }
        s.algorithmName = d.string(forKey: "algorithm")
        return s
    }
}

/// Driver and trust choices common to every command, from the command line and the app's settings.
public final class Context {
    public let settings: AppSettings
    /// Exactly these drivers, with no search, when given with --driver.
    public let explicitDrivers: [String]
    public let extraAnchors: [Certificate]
    private var cachedManager: TokenManager?
    private var cachedScan: (tokens: [TokenSnapshot], drivers: [DriverStatus])?

    public init(settings: AppSettings, explicitDrivers: [String] = [], extraAnchors: [Certificate] = []) {
        self.settings = settings
        self.explicitDrivers = explicitDrivers
        self.extraAnchors = extraAnchors
    }

    /// Reads --driver and --trust-anchor. Settings come from the app unless --no-app-settings is given.
    public static func from(_ args: ParsedArguments) throws -> Context {
        let settings = args.has("no-app-settings") ? AppSettings() : AppSettings.load()
        var drivers: [String] = []
        for path in args.values("driver") {
            guard path.hasPrefix("/") else { throw CLIError.usage("--driver needs an absolute path: \(path)") }
            guard DriverLocator.resolved(path) != nil else { throw CLIError(.noToken, "Driver not found: \(path)") }
            drivers.append(path)
        }
        let anchors = try args.values("trust-anchor").map { try CertificateFile.read(URL(fileURLWithPath: $0)) }
        return Context(settings: settings, explicitDrivers: drivers, extraAnchors: anchors)
    }

    public var trustStore: TrustStore { TrustStore(certificates: TrustStore.moldova.certificates + extraAnchors) }

    public var manager: TokenManager {
        if let m = cachedManager { return m }
        let m = explicitDrivers.isEmpty
            ? TokenManager(folder: settings.driverFolder, extra: settings.extraDrivers, bundled: nil)
            : TokenManager(drivers: explicitDrivers)
        cachedManager = m
        return m
    }

    public func scan() -> (tokens: [TokenSnapshot], drivers: [DriverStatus]) {
        if let s = cachedScan { return s }
        let s = manager.scan(refreshDrivers: true)
        cachedScan = s
        return s
    }

    /// Forgets the last scan, so the next call sees tokens plugged in or removed since.
    public func rescan() { cachedScan = nil }

    public func shutdown() { cachedManager?.shutdown() }

    /// A certificate on a connected token, with the token it lives on.
    public struct Choice {
        public let token: TokenSnapshot
        public let certificate: TokenCertificate
        public var ref: TokenRef {
            TokenRef(driver: token.driver, slot: token.slot, objectID: certificate.objectID, certificateDER: certificate.certificate.der)
        }
    }

    public func certificates(token filter: String? = nil) -> [Choice] {
        scan().tokens.filter { t in
            guard let filter, !filter.isEmpty else { return true }
            return t.serial == filter || t.label == filter
        }.flatMap { t in t.certificates.map { Choice(token: t, certificate: $0) } }
    }

    /// Finds a certificate by its SHA-256 (full, or a unique prefix of at least 8 hex digits), or the only
    /// suitable one when no hash is given.
    public func choose(sha256 wanted: String?, token: String? = nil, purpose: Purpose) throws -> Choice {
        let all = certificates(token: token)
        if all.isEmpty {
            throw CLIError(.noToken, scan().tokens.isEmpty ? "No token found. Connect the token and check 'semna drivers'." : "No certificates on the connected token.")
        }
        if let wanted {
            let w = wanted.lowercased().replacingOccurrences(of: ":", with: "")
            guard w.count >= 8, w.allSatisfy(\.isHexDigit) else {
                throw CLIError.usage("--cert needs the certificate's SHA-256 in hex (at least 8 digits). See 'semna certs'.")
            }
            let hits = all.filter { $0.certificate.certificate.sha256.hex.hasPrefix(w) }
            // The same certificate may be seen through two drivers; that is still one certificate.
            let distinct = Set(hits.map { $0.certificate.certificate.der })
            guard let hit = hits.first else { throw CLIError(.noToken, "No certificate with SHA-256 \(wanted) on the connected tokens.") }
            guard distinct.count == 1 else { throw CLIError.usage("More than one certificate starts with \(wanted). Give more digits.") }
            try purpose.check(hit.certificate.certificate)
            return hit
        }
        let suitable = all.filter { purpose.accepts($0.certificate.certificate) }
        let distinct = Set(suitable.map { $0.certificate.certificate.der })
        guard let only = suitable.first else {
            throw CLIError(.certificate, "No certificate on the token can be used to \(purpose.verb).")
        }
        guard distinct.count == 1 else {
            throw CLIError.usage("Several certificates can \(purpose.verb). Choose one with --cert <sha256> (see 'semna certs').")
        }
        return only
    }

    public enum Purpose {
        case sign, decrypt, export
        var verb: String {
            switch self { case .sign: "sign"; case .decrypt: "decrypt"; case .export: "export" }
        }
        func accepts(_ c: Certificate) -> Bool {
            switch self {
            case .sign: c.canSign && !c.isExpired && !c.keyUsage.contains(.keyCertSign)
            case .decrypt: c.canDecrypt && !c.keyUsage.contains(.keyCertSign)
            case .export: !c.keyUsage.contains(.keyCertSign)
            }
        }
        func check(_ c: Certificate) throws {
            switch self {
            case .sign:
                if c.keyUsage.contains(.keyCertSign) || !c.canSign { throw CLIError(.certificate, "This certificate is not meant for signing.") }
                if c.isExpired { throw CLIError(.certificate, "This certificate expired on \(Format.isoString(c.notAfter)).", kind: "expired") }
                if !c.isRSA { throw CLIError(.certificate, "Only RSA keys are supported.") }
            case .decrypt:
                if c.keyUsage.contains(.keyCertSign) || !c.canDecrypt { throw CLIError(.certificate, "This certificate is not meant for decryption.") }
            case .export: break
            }
        }
    }
}

public enum CertificateFile {
    /// DER or PEM.
    public static func read(_ url: URL) throws -> Certificate {
        let data: Data
        // A regular file of sane size only. Data(contentsOf:) on --trust-anchor /dev/zero read forever and filled
        // memory, and on a FIFO it waited forever.
        do { data = try Files.readRegular(url.path, limit: 1 << 20) } catch { throw CLIError.usage("Cannot read certificate \(url.path).") }
        do { return try parse(data) } catch { throw CLIError.usage("Not a certificate: \(url.path)") }
    }

    public static func parse(_ data: Data) throws -> Certificate {
        if let text = String(data: data, encoding: .utf8), text.contains("BEGIN CERTIFICATE") {
            let body = text.components(separatedBy: .newlines).filter { !$0.hasPrefix("-----") }.joined()
            if let der = Data(base64Encoded: body.trimmingCharacters(in: .whitespacesAndNewlines)) { return try Certificate(der: der) }
        }
        return try Certificate(der: data)
    }

    public static func pem(_ c: Certificate) -> String {
        let b64 = c.der.base64EncodedString(options: [.lineLength64Characters, .endLineWithLineFeed])
        return "-----BEGIN CERTIFICATE-----\n\(b64)\n-----END CERTIFICATE-----\n"
    }
}
