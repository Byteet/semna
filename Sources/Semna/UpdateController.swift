import AppKit
import Observation
import SemnaCore
import SwiftUI

/// Tells the person when semna.md has a newer Semna. It only ever reads https://semna.md/latest.json: at most once a
/// day while the setting is on, and when they press "Check now". It never downloads or installs anything, the
/// download page opens in the browser. Network problems are silent unless the person asked.
@MainActor
@Observable
final class UpdateController {
    static let shared = UpdateController()
    enum ManualResult: Equatable { case current, failed }

    private(set) var available: (release: LatestRelease, version: SemanticVersion)?
    private(set) var checking = false
    /// The answer to the last "Check now", shown in Settings.
    private(set) var manualResult: ManualResult?
    private(set) var lastCheck: Date? = UserDefaults.standard.object(forKey: "updateLastCheck") as? Date
    /// On unless the person turned it off.
    var automatic: Bool = UserDefaults.standard.object(forKey: "updateCheckAutomatic") as? Bool ?? true {
        didSet { UserDefaults.standard.set(automatic, forKey: "updateCheckAutomatic") }
    }
    /// The version whose banner the person closed. The menu bar item stays.
    private(set) var dismissedVersion = UserDefaults.standard.string(forKey: "updateDismissed")

    private var loop: Task<Void, Never>?

    init() {
        // The last answer is kept, so a known update shows at once after a relaunch, and disappears once installed.
        if let data = UserDefaults.standard.data(forKey: "updateLatest") { apply(data) }
    }

    var bannerVisible: Bool {
        guard let available else { return false }
        return available.version.description != dismissedVersion
    }

    var title: String? { available.map { tr("update.available", $0.version.short) } }

    /// Set when the release needs a newer macOS than this Mac has.
    var systemNote: String? {
        guard let r = available?.release, r.needsNewerSystem(than: ProcessInfo.processInfo.operatingSystemVersion), let s = r.minimumSystem else { return nil }
        return tr("update.needsSystem", SemanticVersion(s)?.short ?? s)
    }

    var notes: String? { available?.release.notes(in: Lang.current.rawValue) }

    func start() {
        guard loop == nil else { return }
        var delay = 5.0
        #if DEBUG
        // Snapshot and measurement runs stay offline, unless they point at a local feed to show the banner.
        let env = ProcessInfo.processInfo.environment
        if env["SEMNA_UPDATE_FEED"] != nil { delay = 0.5 } else if env["SEMNA_SNAPSHOT"] != nil || env["SEMNA_QUIT_AFTER"] != nil { return }
        #endif
        loop = Task { [weak self] in
            // A moment after launch, so starting up stays quick.
            try? await Task.sleep(for: .seconds(delay))
            while !Task.isCancelled {
                if let self, self.automatic, UpdateCheck.isDue(lastCheck: self.lastCheck) { await self.check(manual: false) }
                // Waking once an hour costs nothing measurable and catches a Mac that slept through the due time.
                try? await Task.sleep(for: .seconds(3600))
            }
        }
    }

    func checkNow() { Task { await check(manual: true) } }

    func openDownload() {
        guard let url = available?.release.downloadURL else { return }
        NSWorkspace.shared.open(url)
    }

    func dismissBanner() {
        dismissedVersion = available?.version.description
        UserDefaults.standard.set(dismissedVersion, forKey: "updateDismissed")
    }

    private func check(manual: Bool) async {
        guard !checking else { return }
        checking = true
        if manual { manualResult = nil }
        defer { checking = false }
        var feed = UpdateCheck.feed
        #if DEBUG
        // Development: point the check at a local file server to see the banner.
        if let custom = ProcessInfo.processInfo.environment["SEMNA_UPDATE_FEED"].flatMap(URL.init(string:)) { feed = custom }
        #endif
        let source = feed
        let fetched: Data? = await Task.detached(priority: .utility) { try? UpdateCheck.fetch(from: source) }.value
        guard let fetched, (try? UpdateCheck.evaluate(fetched, current: AppInfo.version)) != nil else {
            // Offline, a proxy in the way, or a bad file: say so only when asked, and try again on the next round.
            if manual { manualResult = .failed }
            return
        }
        lastCheck = Date()
        UserDefaults.standard.set(lastCheck, forKey: "updateLastCheck")
        UserDefaults.standard.set(fetched, forKey: "updateLatest")
        apply(fetched)
        if manual { manualResult = available == nil ? .current : nil }
    }

    private func apply(_ data: Data) {
        if case .available(let release, let version)? = try? UpdateCheck.evaluate(data, current: AppInfo.version) {
            available = (release, version)
        } else {
            available = nil
        }
    }
}

/// A quiet line above the token status in the sidebar. Opens the download page, never installs.
struct UpdateBanner: View {
    @Environment(UpdateController.self) private var updates
    @State private var hovering = false

    var body: some View {
        if updates.bannerVisible, let title = updates.title {
            HStack(spacing: 8) {
                Button { updates.openDownload() } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "arrow.down.circle.fill").foregroundStyle(Color.ink)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(title).font(.callout.weight(.medium)).foregroundStyle(Color.sidebarText).lineLimit(2).fixedSize(horizontal: false, vertical: true)
                            Text(updates.systemNote ?? tr("update.download")).font(.caption).foregroundStyle(Color.sidebarText.opacity(0.65)).lineLimit(2)
                        }
                        Spacer(minLength: 0)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help(updates.notes ?? title)
                Button { updates.dismissBanner() } label: { Image(systemName: "xmark").font(.system(size: 9, weight: .bold)) }
                    .buttonStyle(.plain)
                    .foregroundStyle(Color.sidebarText.opacity(hovering ? 0.8 : 0.4))
                    .accessibilityLabel(tr("activity.remove"))
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .background(Color.ink.opacity(0.07), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .onHover { hovering = $0 }
            .transition(.opacity)
        }
    }
}

/// Settings > General: the automatic check, and checking by hand.
struct UpdateSettingsSection: View {
    @Environment(UpdateController.self) private var updates

    var body: some View {
        @Bindable var updates = updates
        Section(tr("update.title")) {
            VStack(alignment: .leading, spacing: 3) {
                Toggle(tr("update.auto"), isOn: $updates.automatic)
                Text(tr("update.auto.hint")).font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
            if let title = updates.title {
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Label(title, systemImage: "arrow.down.circle.fill").foregroundStyle(Color.ink)
                        Spacer()
                        Button(tr("update.download")) { updates.openDownload() }.buttonStyle(.borderedProminent)
                    }
                    if let note = updates.systemNote { Text(note).font(.caption).foregroundStyle(Color.caution) }
                    if let notes = updates.notes {
                        Text(tr("update.notes")).font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                        Text(notes).font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            HStack(spacing: 10) {
                Button(updates.checking ? tr("update.checking") : tr("update.checkNow")) { updates.checkNow() }
                    .disabled(updates.checking)
                if updates.checking {
                    ProgressView().controlSize(.small)
                } else if updates.manualResult == .current {
                    Label(tr("update.current"), systemImage: "checkmark.circle.fill").foregroundStyle(Color.good).font(.callout)
                } else if updates.manualResult == .failed {
                    Text(tr("update.failed")).foregroundStyle(.secondary).font(.callout)
                }
                Spacer()
                if let last = updates.lastCheck {
                    Text(tr("update.lastChecked", Formatters.date(last, time: true))).font(.caption).foregroundStyle(.secondary)
                }
            }
        }
    }
}
