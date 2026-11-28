import AppKit
import Observation
import ServiceManagement
import SwiftUI

/// "Open Semna when a token or card reader is plugged in". Off by default. When on, the login item
/// SemnaLauncher.app (inside Semna.app, see Sources/SemnaLauncher) starts at login and waits for a token's USB
/// arrival. When off it is unregistered, which stops it, so nothing runs at all.
///
/// It is separate from "Start Semna when I log in" (SMAppService.mainApp): that one keeps Semna itself running for
/// websites, this one keeps only the tiny helper running and opens Semna when it is needed. Both can be on.
@MainActor
@Observable
final class TokenLauncherController {
    static let shared = TokenLauncherController()
    static let helperIdentifier = "app.semna.mac.launcher"
    /// Read by the helper too, through Semna's preferences domain.
    static let settingKey = "openOnTokenInsert"

    private(set) var enabled = UserDefaults.standard.bool(forKey: TokenLauncherController.settingKey)
    private(set) var status: SMAppService.Status = .notRegistered
    var problem: String?

    private var service: SMAppService { .loginItem(identifier: Self.helperIdentifier) }

    /// Development builds run from .build have no bundle around them, and so no helper.
    var helperPresent: Bool {
        FileManager.default.fileExists(atPath: Bundle.main.bundleURL.appendingPathComponent("Contents/Library/LoginItems/SemnaLauncher.app").path)
    }

    var needsApproval: Bool { enabled && status == .requiresApproval }

    init() { status = service.status }

    func setEnabled(_ on: Bool) {
        problem = nil
        enabled = on
        UserDefaults.standard.set(on, forKey: Self.settingKey)
        apply()
    }

    /// At launch: the registration follows the setting, in case the app was moved, or macOS reset login items.
    func sync() {
        #if DEBUG
        if ProcessInfo.processInfo.environment["SEMNA_SNAPSHOT"] != nil || ProcessInfo.processInfo.environment["SEMNA_QUIT_AFTER"] != nil { return }
        #endif
        status = service.status
        let registered = status == .enabled || status == .requiresApproval
        // Waiting for approval counts as registered: registering again would only repeat macOS's notice.
        if enabled != registered { apply() }
        if !enabled { stopRunningHelpers() }
    }

    func openLoginItemsSettings() { SMAppService.openSystemSettingsLoginItems() }

    private func apply() {
        guard helperPresent else {
            if enabled { problem = tr("launcher.missing") }
            return
        }
        do {
            if enabled {
                try service.register()
            } else if service.status != .notRegistered {
                try service.unregister()
            }
        } catch {
            // Turning it on can need the person's approval in System Settings, which the status explains.
            if service.status != .requiresApproval { problem = error.localizedDescription }
        }
        status = service.status
        if !enabled { stopRunningHelpers() }
    }

    /// Unregistering stops the helper, and this makes sure of it, so the setting off means nothing runs.
    private func stopRunningHelpers() {
        for app in NSRunningApplication.runningApplications(withBundleIdentifier: Self.helperIdentifier) { app.terminate() }
    }
}

/// Settings > General > Startup.
struct StartupSettingsSection: View {
    @Environment(BrowserLinkController.self) private var link
    @Environment(TokenLauncherController.self) private var launcher

    var body: some View {
        Section(tr("settings.startup")) {
            VStack(alignment: .leading, spacing: 3) {
                Toggle(tr("link.login"), isOn: Binding(get: { link.startsAtLogin }, set: { link.setStartsAtLogin($0) }))
                Text(tr("link.login.hint")).font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
            VStack(alignment: .leading, spacing: 3) {
                Toggle(tr("launcher.toggle"), isOn: Binding(get: { launcher.enabled }, set: { launcher.setEnabled($0) }))
                Text(tr("launcher.hint")).font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
            if launcher.needsApproval {
                HStack {
                    Notice(tone: .caution, text: tr("launcher.approval"))
                    Button(tr("launcher.openSettings")) { launcher.openLoginItemsSettings() }
                }
            }
            if let p = launcher.problem { Notice(tone: .danger, text: p) }
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            launcher.sync()
        }
    }
}
