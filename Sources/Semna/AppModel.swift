import Foundation
import Observation
import SemnaCore
import SwiftUI

/// The screens of the main window. The four modes sit in the toolbar's segmented control, the tools in its
/// Instrumente menu. The token is not a screen: it opens as a panel from the toolbar's token chip.
enum AppSection: String, CaseIterable, Identifiable {
    case sign, verify, history, websites, protect, shred
    var id: String { rawValue }
    var title: String { tr("nav.\(rawValue)") }
    static let modes: [AppSection] = [.sign, .verify, .history, .websites]
    static let tools: [AppSection] = [.protect, .shred]
    var symbol: String {
        switch self {
        case .sign: "signature"
        case .verify: "checkmark.seal"
        case .history: "clock.arrow.circlepath"
        case .protect: "lock.doc"
        case .shred: "flame"
        case .websites: "globe"
        }
    }
}

/// Sheets opened from the token panel.
enum TokenSheet: Identifiable {
    case pin(PINChangeSheet.Mode)
    case certificate(Certificate)
    var id: String {
        switch self {
        case .pin(let m): "pin\(m.id)"
        case .certificate(let c): "cert\(c.sha256.hex)"
        }
    }
}

/// A pending operation that needs the PIN. The sheet checks the PIN first, so a wrong PIN never touches files.
struct PINRequest: Identifiable {
    let id = UUID()
    let token: TokenSnapshot
    let certificate: TokenCertificate
    let action: (TokenSigner) throws -> Void
    /// When present, offered if the timestamp server cannot be reached.
    var withoutTimestamp: ((TokenSigner) throws -> Void)? = nil
}

@MainActor
@Observable
final class AppModel {
    var section: AppSection = .sign
    /// The token panel, a drawer opened from the toolbar's token chip.
    var tokenPanelOpen = false
    /// A sheet the token panel asked for (PIN change, certificate details), shown by the window.
    var tokenSheet: TokenSheet?
    /// A confirmation shown in the token panel after a PIN or PUK change.
    var tokenMessage: String?
    var tokens: [TokenSnapshot] = []
    var drivers: [DriverStatus] = []
    var pinRequest: PINRequest?
    var language: String = Lang.current.rawValue {
        didSet {
            UserDefaults.standard.set(language, forKey: "language")
            if let l = Lang(rawValue: language) { LanguageStore.shared.current = l }
        }
    }

    let signSession = SignSession()
    let verifySession = VerifySession()
    let protectSession = ProtectSession()
    let shredSession = ShredSession()

    /// Files handed to the app, waiting for the current screen to pick them up.
    var pendingFiles: [URL] = []
    /// Share of a batch finished, shown in the PIN sheet while it runs.
    var signProgress: Double?
    /// What the signing in the PIN sheet is doing right now, reported by SemnaCore as each stage starts.
    var signStep: SigningStep?
    /// The file a batch is on, counted from 1, and how many there are.
    var signFile: (index: Int, total: Int)?
    /// Bumped whenever the history changes, so its screen refreshes.
    var historyRevision = 0 { didSet { SpotlightIndex.shared.refresh(history) } }
    let history: SignatureHistory

    let manager: TokenManager
    /// One for the app, so startup does not depend on any window existing.
    static let shared = AppModel()

    private var polling: Task<Void, Never>?
    private let extraAnchors: [Certificate]

    init() {
        let folder = UserDefaults.standard.driverFolder
        #if DEBUG
        // Development hooks for the mock token. Compiled out of release builds.
        if let paths = ProcessInfo.processInfo.environment["SEMNA_DRIVER_PATHS"] {
            manager = TokenManager(drivers: paths.split(separator: ":").map(String.init))
        } else {
            manager = TokenManager(folder: folder, extra: UserDefaults.standard.extraDrivers)
        }
        extraAnchors = ProcessInfo.processInfo.environment["SEMNA_EXTRA_ANCHOR"]
            .flatMap { try? Data(contentsOf: URL(fileURLWithPath: $0)) }
            .flatMap { try? Certificate(der: $0) }.map { [$0] } ?? []
        if let start = ProcessInfo.processInfo.environment["SEMNA_SECTION"] {
            if let s = AppSection(rawValue: start) { section = s }
        }
        history = SignatureHistory(url: ProcessInfo.processInfo.environment["SEMNA_HISTORY_PATH"].map { URL(fileURLWithPath: $0) } ?? SignatureHistory.defaultURL)
        pendingFiles = (ProcessInfo.processInfo.environment["SEMNA_OPEN_FILE"] ?? "").split(separator: ":").map { URL(fileURLWithPath: String($0)) }
        #else
        manager = TokenManager(folder: folder, extra: UserDefaults.standard.extraDrivers)
        extraAnchors = []
        history = SignatureHistory()
        #endif
    }

    /// Development: with SEMNA_DRIVER_PATHS the app talks to those drivers only (the mock token). Settings must not
    /// swap them for the installed ones, or a test run would reach a real token that happens to be plugged in.
    static var driversPinned: Bool {
        #if DEBUG
        ProcessInfo.processInfo.environment["SEMNA_DRIVER_PATHS"] != nil
        #else
        false
        #endif
    }

    var trustStore: TrustStore { TrustStore(certificates: TrustStore.moldova.certificates + extraAnchors) }

    var token: TokenSnapshot? { tokens.first }

    /// Routes files from Finder or the Dock: anything already signed goes to Verify, the rest to Sign.
    func open(_ urls: [URL]) {
        let files = urls.filter(\.isFileURL)
        guard !files.isEmpty else { return }
        section = files.count == 1 && Self.isSignedFile(files[0]) ? .verify : .sign
        pendingFiles = files
    }

    private static func isSignedFile(_ url: URL) -> Bool {
        guard let data = try? Data(contentsOf: url, options: .mappedIfSafe) else { return false }
        if data.prefix(1024).range(of: Data("%PDF-".utf8)) != nil { return PDFVerifier.hasSignatures(data) }
        if ["p7s", "p7m"].contains(url.pathExtension.lowercased()) { return CAdES.looksLikeSignature(data) }
        return url.pathExtension.lowercased() == "xml" && XAdES.looksLikeSignature(data)
    }

    func takePendingFiles() -> [URL] {
        defer { pendingFiles = [] }
        return pendingFiles
    }

    /// Asks the window for a sheet over the token panel.
    func presentTokenSheet(_ sheet: TokenSheet) {
        tokenSheet = sheet
    }

    func verify(_ url: URL) {
        section = .verify
        pendingFiles = [url]
    }

    /// Writes a record if the user keeps a history. A failure here never affects the signature itself.
    func makeLogger() -> (SignatureRecord) -> Void {
        let history = self.history
        return { record in
            guard UserDefaults.standard.keepHistory else { return }
            try? history.add(record)
            Task { @MainActor in self.historyRevision += 1 }
        }
    }

    var preferredAlgorithm: SignatureAlgorithm {
        let name = UserDefaults.standard.string(forKey: "algorithm")
        return SignatureAlgorithm.available(pss: tokens.contains(where: \.supportsPSS)).first { $0.name == name } ?? .standard
    }

    var signingCertificates: [(token: TokenSnapshot, certificate: TokenCertificate)] {
        tokens.flatMap { t in
            t.certificates.filter { $0.certificate.canSign && !$0.certificate.isExpired && !$0.certificate.keyUsage.contains(.keyCertSign) }.map { (t, $0) }
        }
    }

    var decryptionCertificates: [(token: TokenSnapshot, certificate: TokenCertificate)] {
        tokens.flatMap { t in t.certificates.filter { $0.certificate.canDecrypt && !$0.certificate.keyUsage.contains(.keyCertSign) }.map { (t, $0) } }
    }

    func startPolling() {
        guard polling == nil else { return }
        polling = Task { [weak self] in
            var fingerprint = await Self.readers()
            await self?.refresh(refreshDrivers: true)
            var sinceScan = 0
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(2))
                sinceScan += 2
                let current = await Self.readers()
                let changed = current != fingerprint
                fingerprint = current
                // With a reader attached a token can come and go without the reader changing, so look more often.
                // The slow pass also catches tokens that do not appear as PC/SC readers.
                let interval = current.isEmpty ? 30 : 6
                if changed || sinceScan >= interval {
                    sinceScan = 0
                    await self?.refresh(refreshDrivers: changed || current.isEmpty)
                }
            }
        }
    }

    private nonisolated static func readers() async -> String {
        await Task.detached(priority: .utility) { TokenManager.readerFingerprint() }.value
    }

    func refresh(refreshDrivers: Bool = false) async {
        let m = manager
        let result = await Task.detached(priority: .utility) { m.scan(refreshDrivers: refreshDrivers) }.value
        if result.tokens != tokens { tokens = result.tokens }
        if result.drivers != drivers { drivers = result.drivers }
    }

    func ref(_ token: TokenSnapshot, _ certificate: TokenCertificate) -> TokenRef {
        TokenRef(driver: token.driver, slot: token.slot, objectID: certificate.objectID, certificateDER: certificate.certificate.der)
    }

    /// The folder searched before the usual install paths. nil goes back to the automatic search only.
    func changeDriverFolder(_ url: URL?) {
        UserDefaults.standard.set(url?.path, forKey: "driverFolder")
        if Self.driversPinned { return }
        let m = manager, extra = UserDefaults.standard.extraDrivers
        Task {
            await Task.detached(priority: .userInitiated) { m.configure(folder: url?.path, extra: extra) }.value
            await refresh(refreshDrivers: true)
        }
    }

    /// A driver the user chose. It runs inside Semna, so only their explicit choice ever adds one.
    func addDriver(_ url: URL) {
        var list = UserDefaults.standard.extraDrivers
        if !list.contains(url.path) { list.append(url.path) }
        setExtraDrivers(list)
    }

    func removeDriver(_ path: String) {
        // Settings shows the resolved path, while the list keeps what the user picked.
        setExtraDrivers(UserDefaults.standard.extraDrivers.filter { $0 != path && DriverLocator.resolved($0) != path })
    }

    private func setExtraDrivers(_ list: [String]) {
        UserDefaults.standard.set(list, forKey: "extraDrivers")
        if Self.driversPinned { return }
        let m = manager, folder = UserDefaults.standard.driverFolder
        Task {
            await Task.detached(priority: .userInitiated) { m.configure(folder: folder, extra: list) }.value
            await refresh(refreshDrivers: true)
        }
    }
}

extension UserDefaults {
    var timestampServer: String { string(forKey: "tsaServer") ?? Timestamp.defaultServer }
    /// On unless the user turned it off.
    var checkRevocation: Bool { object(forKey: "checkRevocation") as? Bool ?? true }
    var extraDrivers: [String] { stringArray(forKey: "extraDrivers") ?? [] }
    /// The optional folder chosen in Settings. Empty or unset means only the automatic search.
    var driverFolder: String? { string(forKey: "driverFolder").flatMap { $0.isEmpty ? nil : $0 } }
    var keepHistory: Bool { object(forKey: "keepHistory") as? Bool ?? true }
    /// The folder that receives a copy of every signed file. nil when the setting is off.
    var signedCopiesFolder: String? { string(forKey: "signedCopiesFolder").flatMap { $0.isEmpty ? nil : $0 } }
}
