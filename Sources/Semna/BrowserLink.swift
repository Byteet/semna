import AppKit
import Observation
import PDFKit
import SemnaCore
import ServiceManagement
import SwiftUI

/// Runs the browser link. Off until the user turns it on, and everything it needs lives inside Semna.
@MainActor
@Observable
final class BrowserLinkController {
    static let shared = BrowserLinkController()
    static let port: UInt16 = 18443
    /// MoldSign also answers on plain http here, and some sites, such as business.maib.md, only use this one.
    /// It is bound to this Mac only, and every request still goes through the allowed list, the sharing question,
    /// and your approval with PIN.
    static let plainPort: UInt16 = 18480
    private var plainServer: BrowserLinkServer?
    private var plainRetries = 0
    enum Status: Equatable { case off, starting, on, needsTrust, portBusy, failed(String) }

    var status: Status = .off
    var entries: [LinkLogEntry] = []
    var events: [WebsiteEvent] = []
    var blockedSites: [BlockedSite] = []
    /// Problems that arrived since the Websites screen was last open, shown as a count in the sidebar.
    var unseenProblems = 0
    private var seenProblemIDs: Set<UUID> = []
    private var countedOnce = false
    let activity: WebsiteActivity
    var problem: String?
    var moldSignReplaced = false
    var startsAtLogin = SMAppService.mainApp.status == .enabled

    private(set) var isEnabled = UserDefaults.standard.bool(forKey: "browserLinkEnabled")
    /// Websites you agreed may read your certificate.
    var sharedSites: [String] = UserDefaults.standard.stringArray(forKey: "browserLinkConsent") ?? []
    let consent = SiteConsent(
        granted: UserDefaults.standard.stringArray(forKey: "browserLinkConsent") ?? [],
        ask: { origin in await BrowserLinkController.askConsent(origin) },
        save: { list in
            UserDefaults.standard.set(list, forKey: "browserLinkConsent")
            Task { @MainActor in BrowserLinkController.shared.sharedSites = list }
        })
    private var portRetries = 0

    private static func askConsent(_ origin: String) async -> Bool {
        let name = shared.model?.signingCertificates.first?.certificate.certificate.displayName
        let yes = await BrowserConsentPresenter.shared.ask(origin: origin, certificateName: name)
        if !yes { shared.activity.add(WebsiteEvent(origin: origin, outcome: .refused, reason: .notShared)) }
        return yes
    }

    func stopSharing(_ origin: String) {
        Task { await consent.revoke(origin) }
    }

    init() {
        #if DEBUG
        activity = WebsiteActivity(url: ProcessInfo.processInfo.environment["SEMNA_ACTIVITY_PATH"].map { URL(fileURLWithPath: $0) } ?? WebsiteActivity.defaultURL)
        #else
        activity = WebsiteActivity()
        #endif
        events = activity.events
        blockedSites = activity.blockedSites
        seenProblemIDs = Set(events.filter(\.isProblem).map(\.id))
    }

    private weak var model: AppModel?
    var modelReference: AppModel? { model }
    private var server: BrowserLinkServer?
    private var bridge: BrowserBridge?
    private var material: LocalIdentity.Material?

    var isListening: Bool { status == .on }
    /// Exact origins the user allows, saved between launches. msign.gov.md is the starting point.
    var allowedSites: [String] = UserDefaults.standard.stringArray(forKey: "browserLinkSites") ?? BrowserBridge.defaultAllowedOrigins {
        didSet {
            UserDefaults.standard.set(allowedSites, forKey: "browserLinkSites")
            allowedSnapshot.set(allowedSites)
        }
    }
    /// Read off the main thread by the server, so a removal applies to the very next request.
    private let allowedSnapshot = AllowedSnapshot(UserDefaults.standard.stringArray(forKey: "browserLinkSites") ?? BrowserBridge.defaultAllowedOrigins)

    func addSite(_ origin: String) {
        if !allowedSites.contains(origin) { allowedSites.append(origin) }
        removeBlocked(origin)
        SiteIconStore.shared.refreshIfNeeded(origin)
    }

    func removeBlocked(_ origin: String) {
        activity.removeBlocked(origin: origin)
        refreshEvents()
        blockedSites = activity.blockedSites
    }

    func removeSite(_ origin: String) {
        allowedSites.removeAll { $0 == origin }
        stopSharing(origin)
        WebsiteStampPlacement.forget(origin: origin)
        SiteIconStore.shared.forget(origin)
    }

    // MoldSign's login item. Moved aside, never deleted, so it can be put back exactly.
    private static let agentName = "md.gov.stisc.MoldSign"
    private var agentURL: URL { FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/LaunchAgents/\(Self.agentName).plist") }
    private var parkedURL: URL { SignatureHistory.defaultURL.deletingLastPathComponent().appendingPathComponent("disabled/\(Self.agentName).plist") }

    func connect(_ model: AppModel) {
        self.model = model
        moldSignReplaced = FileManager.default.fileExists(atPath: parkedURL.path)
        #if DEBUG
        // A screenshot run must not take the port or touch the login item.
        if ProcessInfo.processInfo.environment["SEMNA_SNAPSHOT"] != nil || ProcessInfo.processInfo.environment["SEMNA_QUIT_AFTER"] != nil { return }
        #endif
        if isEnabled { start() }
    }

    func setEnabled(_ on: Bool) {
        isEnabled = on
        UserDefaults.standard.set(on, forKey: "browserLinkEnabled")
        problem = nil
        portRetries = 0
        if on { start() } else { stop() }
    }

    private func start() {
        do {
            let m = try LocalIdentity.loadOrCreate()
            material = m
            guard LocalIdentity.isTrusted(m.certificate) else {
                status = .needsTrust
                return
            }
            listen(m)
        } catch {
            status = .failed(error.message)
        }
    }

    func trustCertificate() {
        guard let material else { return start() }
        problem = nil
        do {
            try LocalIdentity.requestTrust(material.certificate)
            if LocalIdentity.isTrusted(material.certificate) { listen(material) } else { status = .needsTrust }
        } catch {
            problem = error.message
        }
    }

    /// Stops MoldSign's login item taking the port before Semna at the next login. It is moved aside, never deleted.
    private func parkMoldSignAgent() throws {
        let fm = FileManager.default
        guard fm.fileExists(atPath: agentURL.path) else { return }
        _ = Self.launchctl(["bootout", "gui/\(getuid())/\(Self.agentName)"])
        try fm.createDirectory(at: parkedURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        if fm.fileExists(atPath: parkedURL.path) {
            _ = try fm.replaceItemAt(parkedURL, withItemAt: agentURL)
        } else {
            try fm.moveItem(at: agentURL, to: parkedURL)
        }
        moldSignReplaced = true
    }

    private func listen(_ material: LocalIdentity.Material) {
        server?.stop()
        plainServer?.stop()
        guard let model else { return }
        do { try parkMoldSignAgent() } catch { problem = error.message }
        let bridge = BrowserBridge(
            expectedHosts: ["\(LocalIdentity.host):\(Self.port)", "\(LocalIdentity.host):\(Self.plainPort)", "localhost:\(Self.plainPort)", "127.0.0.1:\(Self.plainPort)"],
            allowed: { [allowedSnapshot] in allowedSnapshot.value },
            certificates: { @MainActor [weak model] in
                model?.signingCertificates.map { ($0.certificate.certificate, $0.token.label) } ?? []
            },
            approver: { request in try await BrowserApprovalPresenter.shared.present(request) },
            consent: { [consent] origin in await consent.check(origin) },
            activity: activity)
        self.bridge = bridge
        let server = BrowserLinkServer(bridge: bridge)
        server.onState = { [weak self] state in
            Task { @MainActor in self?.apply(state) }
        }
        self.server = server
        do { try server.start(port: Self.port, identity: material.identity) } catch { status = .failed(error.message) }
        startPlain(bridge)
    }

    private func startPlain(_ bridge: BrowserBridge) {
        let plain = BrowserLinkServer(bridge: bridge)
        plain.onState = { [weak self] state in
            Task { @MainActor in self?.applyPlain(state, bridge) }
        }
        plainServer = plain
        do { try plain.start(port: Self.plainPort, identity: nil) } catch { problem = error.message }
    }

    private func applyPlain(_ state: BrowserLinkServer.State, _ bridge: BrowserBridge) {
        switch state {
        case .ready:
            plainRetries = 0
            if problem == tr("link.plain.busy") { problem = nil }
        case .portBusy, .failed:
            // Same patience as the main address while MoldSign lets go of its ports.
            if plainRetries < 4, isEnabled {
                plainRetries += 1
                Task {
                    try? await Task.sleep(for: .seconds(1.5))
                    if isEnabled, self.bridge === bridge { startPlain(bridge) }
                }
            } else {
                problem = tr("link.plain.busy")
            }
        default: break
        }
    }

    private func apply(_ state: BrowserLinkServer.State) {
        switch state {
        case .starting: status = .starting
        case .ready:
            status = .on
            portRetries = 0
        case .portBusy:
            // MoldSign's service needs a moment to let go of the port after being stopped.
            if portRetries < 4 {
                portRetries += 1
                status = .starting
                Task {
                    try? await Task.sleep(for: .seconds(1.5))
                    if isEnabled { start() }
                }
            } else {
                status = .portBusy
            }
        case .failed(let why): status = .failed(why)
        case .stopped: if !isEnabled { status = .off }
        }
    }

    private func stop() {
        server?.stop()
        server = nil
        plainServer?.stop()
        plainServer = nil
        plainRetries = 0
        bridge = nil
        status = .off
    }

    func refreshActivity() {
        entries = bridge?.log ?? []
        refreshEvents()
    }

    func refreshEvents() {
        let latest = activity.events
        if latest != events {
            events = latest
            blockedSites = activity.blockedSites
        }
        unseenProblems = latest.filter { $0.isProblem && !seenProblemIDs.contains($0.id) }.count
    }

    func markProblemsSeen() {
        seenProblemIDs.formUnion(events.filter(\.isProblem).map(\.id))
        unseenProblems = 0
    }

    /// Errors shown only on a website's own page can't reach Semna, so the user records them here.
    func addSiteError(origin: String, message: String, requestID: String) {
        let id = requestID.trimmingCharacters(in: .whitespacesAndNewlines)
        activity.add(WebsiteEvent(origin: origin, outcome: .siteError, message: message.trimmingCharacters(in: .whitespacesAndNewlines), requestID: id.isEmpty ? nil : id))
        refreshEvents()
        markProblemsSeen()
    }

    var activityReport: String {
        let f = ISO8601DateFormatter()
        let outcomes = events.prefix(50).map { "\(f.string(from: $0.date)) \($0.host) \($0.outcome.rawValue) reason=\($0.reason?.rawValue ?? "-") format=\($0.signFormat ?? "-") contentType=\($0.contentType ?? "-") signatureType=\($0.signatureType ?? "-") algorithm=\($0.requestedAlgorithm ?? "-") size=\($0.documentSize ?? 0) existingSignatures=\($0.existingSignatures) alreadyYours=\($0.alreadySignedByYou)" }
        return (outcomes + ["--- routes"] + entries.map { "\(f.string(from: $0.date)) \($0.method) \($0.path) origin=\($0.origin) status=\($0.status) accept=\($0.accept) type=\($0.contentType) \($0.note)" }).joined(separator: "\n")
    }

    /// Stops MoldSign's login item and moves it aside. It leaves every MoldSign file in place.
    func replaceMoldSignServer() {
        problem = nil
        portRetries = 0
        _ = Self.launchctl(["bootout", "gui/\(getuid())/\(Self.agentName)"])
        do {
            try parkMoldSignAgent()
        } catch {
            problem = error.message
            return
        }
        Task {
            // The server needs a moment to let go of the port.
            try? await Task.sleep(for: .seconds(2))
            start()
            try? await Task.sleep(for: .seconds(1))
            if status == .portBusy { problem = tr("link.replace.still") }
        }
    }

    func restoreMoldSignServer() {
        problem = nil
        setEnabled(false)
        do {
            try FileManager.default.moveItem(at: parkedURL, to: agentURL)
            _ = Self.launchctl(["bootstrap", "gui/\(getuid())", agentURL.path])
            moldSignReplaced = false
        } catch {
            problem = error.message
        }
    }

    private static func launchctl(_ arguments: [String]) -> Int32 {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/bin/launchctl")
        p.arguments = arguments
        p.standardOutput = FileHandle.nullDevice
        p.standardError = FileHandle.nullDevice
        do { try p.run() } catch { return -1 }
        p.waitUntilExit()
        return p.terminationStatus
    }

    func setStartsAtLogin(_ on: Bool) {
        problem = nil
        do {
            if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
        } catch {
            problem = error.localizedDescription
        }
        startsAtLogin = SMAppService.mainApp.status == .enabled
    }

    func removeCertificate() {
        setEnabled(false)
        LocalIdentity.remove()
        material = nil
    }
}

/// Website signing, in the main window so it is easy to find.
struct WebsitesView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(tr("link.title")).font(.system(size: 30, weight: .medium, design: .serif)).padding(.horizontal, 32).padding(.top, 32)
            BrowserSettings()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Color.canvas)
    }
}

struct BrowserSettings: View {
    @Environment(BrowserLinkController.self) private var link

    private var enabled: Binding<Bool> { Binding(get: { link.isEnabled }, set: { link.setEnabled($0) }) }

    private var stateText: String {
        switch link.status {
        case .off: tr("link.state.off")
        case .starting: tr("link.state.starting")
        case .on: tr("link.state.on")
        case .needsTrust: tr("link.state.untrusted")
        case .portBusy: tr("link.state.busy")
        case .failed: tr("link.state.failed")
        }
    }
    private var stateColor: Color {
        switch link.status {
        case .on: .good
        case .off, .starting: .secondary
        case .needsTrust, .portBusy: .caution
        case .failed: .danger
        }
    }

    var body: some View {
        Form {
            Section {
                Text(tr("link.about")).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                Toggle(tr("link.toggle"), isOn: enabled)
                HStack(spacing: 8) {
                    Circle().fill(stateColor).frame(width: 8, height: 8)
                    Text(stateText)
                }
                if case .failed(let why) = link.status { Text(why).font(.caption).foregroundStyle(.secondary) }
            }
            if link.status == .needsTrust {
                Section {
                    Text(tr("link.trust.explain")).fixedSize(horizontal: false, vertical: true)
                    Button(tr("link.trust.button")) { link.trustCertificate() }
                }
            }
            if link.status == .portBusy {
                Section {
                    Text(tr("link.replace.explain")).fixedSize(horizontal: false, vertical: true)
                    Button(tr("link.replace.button")) { link.replaceMoldSignServer() }
                }
            }
            if let p = link.problem { Section { Notice(tone: .danger, text: p) } }
            Section {
                Toggle(tr("link.login"), isOn: Binding(get: { link.startsAtLogin }, set: { link.setStartsAtLogin($0) }))
                Text(tr("link.login.hint")).font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                if link.moldSignReplaced {
                    Text(tr("link.parked")).font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                    Button(tr("link.restore.button")) { link.restoreMoldSignServer() }
                }
            }
            Section { WebsiteStampSetting() }
            AllowedSitesSection()
            BlockedSitesSection()
            ActivitySection()
            Section(tr("activity.technical")) {
                if link.entries.isEmpty {
                    Text(tr("link.activity.empty")).foregroundStyle(.secondary)
                } else {
                    ForEach(link.entries.suffix(8).reversed()) { e in
                        HStack {
                            Text("\(e.status)").font(.system(.caption, design: .monospaced)).foregroundStyle(e.status < 400 ? Color.good : Color.danger)
                            Text("\(e.method) \(e.path)").font(.system(.caption, design: .monospaced)).lineLimit(1).truncationMode(.middle)
                            Spacer()
                            Text(e.note).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                        }
                    }
                }
                HStack {
                    Button(tr("link.activity.copy")) {
                        NSPasteboard.general.clearContents()
                        NSPasteboard.general.setString(link.activityReport, forType: .string)
                    }
                    .disabled(link.entries.isEmpty)
                    Spacer()
                    Button(tr("link.reset"), role: .destructive) { link.removeCertificate() }
                }
            }
        }
        .formStyle(.grouped)
        .scrollContentBackground(.hidden)
        .task {
            while !Task.isCancelled {
                link.refreshActivity()
                link.markProblemsSeen()
                try? await Task.sleep(for: .seconds(2))
            }
        }
    }
}

/// Thread-safe copy of the allowlist for the server.
final class AllowedSnapshot: @unchecked Sendable {
    private let lock = NSLock()
    private var sites: Set<String>
    init(_ list: [String]) { sites = Set(list) }
    func set(_ list: [String]) { lock.lock(); sites = Set(list); lock.unlock() }
    var value: Set<String> { lock.lock(); defer { lock.unlock() }; return sites }
}

struct AllowedSitesSection: View {
    @Environment(BrowserLinkController.self) private var link
    @State private var input = ""
    @State private var problem: String?
    @State private var pendingAdd: String?

    private var suggestions: [String] { AllowedSites.suggestions.filter { !link.allowedSites.contains($0) } }

    var body: some View {
        Section(tr("link.sites")) {
            Text(tr("sites.explain")).font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            Text(tr("sites.icons")).font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            if link.allowedSites.isEmpty {
                Text(tr("sites.empty")).foregroundStyle(.secondary)
            }
            ForEach(link.allowedSites, id: \.self) { site in
                HStack(spacing: 10) {
                    SiteIconView(origin: site, size: 22)
                    VStack(alignment: .leading, spacing: 2) {
                        Label { Text(site).font(.system(.callout, design: .monospaced)).textSelection(.enabled) } icon: {
                            Image(systemName: "lock.fill").font(.caption2).foregroundStyle(Color.good)
                        }
                        Text(link.sharedSites.contains(site) ? tr("sites.consent.yes") : tr("sites.consent.no")).font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    if link.sharedSites.contains(site) {
                        Button(tr("sites.consent.stop")) { link.stopSharing(site) }.buttonStyle(.link).font(.caption)
                    }
                    Button { link.removeSite(site) } label: { Image(systemName: "minus.circle.fill") }
                        .buttonStyle(.plain)
                        .foregroundStyle(.secondary)
                        .accessibilityLabel(tr("activity.remove"))
                        .help(tr("activity.remove"))
                }
            }
            HStack {
                TextField("", text: $input, prompt: Text(tr("sites.placeholder")))
                    .labelsHidden()
                    .multilineTextAlignment(.leading)
                    .textFieldStyle(.roundedBorder)
                    .onSubmit(add)
                Button(tr("activity.add.save"), action: add).disabled(input.trimmingCharacters(in: .whitespaces).isEmpty)
                Menu(tr("sites.suggestions")) {
                    ForEach(suggestions, id: \.self) { site in
                        Button(site) { pendingAdd = site }
                    }
                }
                .fixedSize()
                .disabled(suggestions.isEmpty)
            }
            if let problem { Notice(tone: .caution, text: problem) }
        }
        // Allowed sites without an icon yet (or with one older than 30 days) get one, only while this screen is open.
        .onAppear { link.allowedSites.forEach { SiteIconStore.shared.refreshIfNeeded($0) } }
        .confirmationDialog(tr("sites.confirm.title", (pendingAdd.flatMap { URL(string: $0)?.host }) ?? ""), isPresented: Binding(get: { pendingAdd != nil }, set: { if !$0 { pendingAdd = nil } }), titleVisibility: .visible) {
            Button(tr("activity.add.save")) {
                if let site = pendingAdd { link.addSite(site) }
                pendingAdd = nil
                input = ""
            }
            Button(tr("common.cancel"), role: .cancel) { pendingAdd = nil }
        } message: {
            Text(tr("sites.confirm.body"))
        }
    }

    private func add() {
        problem = nil
        switch AllowedSites.normalize(input) {
        case .success(let origin):
            if link.allowedSites.contains(origin) { input = "" } else { pendingAdd = origin }
        case .failure(.notHTTPS): problem = tr("sites.err.https")
        case .failure(.wildcard): problem = tr("sites.err.wildcard")
        case .failure(.notAWebsite): problem = tr("sites.err.invalid")
        }
    }
}

/// Websites that tried to use Semna without being on the allowed list.
struct BlockedSitesSection: View {
    @Environment(BrowserLinkController.self) private var link
    @State private var pendingAllow: String?

    private func canAllow(_ origin: String) -> String? {
        if case .success(let normalized) = AllowedSites.normalize(origin) { return normalized }
        return nil
    }

    var body: some View {
        Section(tr("blocked.title")) {
            Text(tr("blocked.explain")).font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            if link.blockedSites.isEmpty {
                Text(tr("blocked.empty")).foregroundStyle(.secondary)
            }
            ForEach(link.blockedSites) { site in
                HStack(spacing: 10) {
                    Image(systemName: "hand.raised.fill").font(.caption).foregroundStyle(Color.caution)
                    VStack(alignment: .leading, spacing: 2) {
                        // The page supplies this text, so it is shown as plain text on one line.
                        Text(verbatim: site.origin).font(.system(.callout, design: .monospaced)).lineLimit(1).truncationMode(.middle).textSelection(.enabled)
                        Text(tr("blocked.attempts", site.attempts, Formatters.date(site.last, time: true))).font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    if let origin = canAllow(site.origin) {
                        Button(tr("blocked.allow")) { pendingAllow = origin }.buttonStyle(.link).font(.caption)
                    }
                    Button { link.removeBlocked(site.origin) } label: { Image(systemName: "minus.circle.fill") }
                        .buttonStyle(.plain)
                        .foregroundStyle(.secondary)
                        .accessibilityLabel(tr("activity.remove"))
                        .help(tr("activity.remove"))
                }
            }
        }
        .confirmationDialog(tr("sites.confirm.title", (pendingAllow.flatMap { URL(string: $0)?.host }) ?? ""), isPresented: Binding(get: { pendingAllow != nil }, set: { if !$0 { pendingAllow = nil } }), titleVisibility: .visible) {
            Button(tr("activity.add.save")) {
                if let site = pendingAllow { link.addSite(site) }
                pendingAllow = nil
            }
            Button(tr("common.cancel"), role: .cancel) { pendingAllow = nil }
        } message: {
            Text(tr("sites.confirm.body"))
        }
    }
}

struct ActivitySection: View {
    @Environment(BrowserLinkController.self) private var link
    @State private var adding = false
    @State private var confirmingClear = false

    /// Blocked websites have their own section.
    private var shown: [WebsiteEvent] { link.events.filter { $0.outcome != .blocked } }

    var body: some View {
        Section(tr("activity.title")) {
            Text(tr("activity.limits")).font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            if shown.isEmpty {
                Text(tr("activity.empty")).foregroundStyle(.secondary)
            } else {
                ForEach(shown.prefix(25)) { event in
                    ActivityRow(event: event)
                        .contextMenu {
                            if event.outcome == .delivered {
                                Button(tr("activity.markAccepted")) {
                                    link.activity.update(event.id) { $0.outcome = .siteAccepted }
                                    link.refreshEvents()
                                }
                            }
                            if let id = event.requestID {
                                Button(tr("common.copy")) {
                                    NSPasteboard.general.clearContents()
                                    NSPasteboard.general.setString(id, forType: .string)
                                }
                            }
                            Button(tr("activity.remove"), role: .destructive) {
                                link.activity.remove([event.id])
                                link.refreshEvents()
                            }
                        }
                }
            }
            HStack {
                Button(tr("activity.add")) { adding = true }
                Spacer()
                Button(tr("activity.clear"), role: .destructive) { confirmingClear = true }.disabled(shown.isEmpty)
            }
        }
        .sheet(isPresented: $adding) { AddSiteErrorSheet() }
        .confirmationDialog(tr("activity.clear"), isPresented: $confirmingClear, titleVisibility: .visible) {
            Button(tr("activity.clear"), role: .destructive) {
                link.activity.clearActivity()
                link.refreshEvents()
            }
            Button(tr("common.cancel"), role: .cancel) {}
        }
    }
}

private struct ActivityRow: View {
    let event: WebsiteEvent

    private var symbol: String {
        switch event.outcome {
        case .waiting: "hourglass"
        case .signed: "signature"
        case .delivered: "paperplane.fill"
        case .siteAccepted: "checkmark.seal.fill"
        case .cancelled: "xmark.circle"
        case .expired: "clock.badge.exclamationmark"
        case .blocked: "hand.raised.fill"
        case .failed, .refused, .siteError: "exclamationmark.octagon.fill"
        }
    }
    private var color: Color {
        switch event.outcome {
        case .delivered, .siteAccepted: .good
        case .waiting, .signed, .cancelled: .secondary
        case .expired, .blocked: .caution
        case .failed, .refused, .siteError: .danger
        }
    }
    private var details: String {
        var parts: [String] = [event.host]
        if let f = event.signFormat { parts.append(f) }
        if let size = event.documentSize { parts.append(ByteCountFormatter.string(fromByteCount: Int64(size), countStyle: .file)) }
        return parts.joined(separator: ", ")
    }

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            SiteIconView(origin: event.origin, size: 22)
            VStack(alignment: .leading, spacing: 2) {
                Label { Text(tr("activity.outcome.\(event.outcome.rawValue)")).font(.body.weight(.medium)) } icon: {
                    Image(systemName: symbol).foregroundStyle(color)
                }
                if let m = event.message, !m.isEmpty { Text(m).fixedSize(horizontal: false, vertical: true) }
                if let r = event.reason { Text(tr("activity.reason.\(r.rawValue)")).font(.callout).foregroundStyle(.secondary) }
                if event.alreadySignedByYou { Text(tr("activity.flag.alreadySigned")).font(.callout).foregroundStyle(Color.caution) }
                Text(details).font(.caption).foregroundStyle(.secondary)
                if let id = event.requestID {
                    Text("\(tr("activity.requestID")): \(id)").font(.system(.caption, design: .monospaced)).foregroundStyle(.secondary).textSelection(.enabled).lineLimit(1).truncationMode(.middle)
                }
            }
            Spacer(minLength: 8)
            Text(Formatters.compactDate(event.date)).font(.caption).foregroundStyle(.secondary)
        }
        .padding(.vertical, 2)
    }
}

private struct AddSiteErrorSheet: View {
    @Environment(BrowserLinkController.self) private var link
    @Environment(\.dismiss) private var dismiss
    @State private var message = ""
    @State private var requestID = ""
    @State private var site = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(tr("activity.add")).font(.system(size: 20, weight: .medium, design: .serif))
            if link.allowedSites.count > 1 {
                Picker(tr("activity.add.site"), selection: $site) {
                    ForEach(link.allowedSites, id: \.self) { Text(URL(string: $0)?.host ?? $0).tag($0) }
                }
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(tr("activity.add.message")).font(.caption).foregroundStyle(.secondary)
                TextField("", text: $message, axis: .vertical).lineLimit(2...4).textFieldStyle(.roundedBorder)
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(tr("activity.add.request")).font(.caption).foregroundStyle(.secondary)
                TextField("", text: $requestID).textFieldStyle(.roundedBorder).font(.system(.body, design: .monospaced))
            }
            HStack {
                Spacer()
                Button(tr("common.cancel"), role: .cancel) { dismiss() }.keyboardShortcut(.cancelAction)
                Button(tr("activity.add.save")) {
                    link.addSiteError(origin: site.isEmpty ? (link.allowedSites.first ?? "") : site, message: message, requestID: requestID)
                    dismiss()
                }
                .keyboardShortcut(.defaultAction)
                .buttonStyle(.borderedProminent)
                .disabled(message.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
        .padding(22)
        .frame(width: 460)
        .onAppear { site = link.allowedSites.first ?? "" }
    }
}

/// Shows approvals in a panel of their own, so they appear even with the main window closed.
/// Asks, once per website, before your certificate is shared with it.
@MainActor
final class BrowserConsentPresenter {
    static let shared = BrowserConsentPresenter()
    private static let timeout: Duration = .seconds(120)

    func ask(origin: String, certificateName: String?) async -> Bool {
        await withCheckedContinuation { (continuation: CheckedContinuation<Bool, Never>) in
            var panel: NSPanel?
            var finished = false
            let finish: (Bool) -> Void = { answer in
                guard !finished else { return }
                finished = true
                panel?.close()
                panel = nil
                continuation.resume(returning: answer)
            }
            let view = BrowserConsentView(origin: origin, certificateName: certificateName, onAnswer: finish)
            panel = BrowserApprovalPresenter.showPanel(view, size: NSSize(width: 460, height: 340), fitsContent: true) { finish(false) }
            Task {
                try? await Task.sleep(for: Self.timeout)
                finish(false)
            }
        }
    }
}

struct BrowserConsentView: View {
    let origin: String
    let certificateName: String?
    let onAnswer: (Bool) -> Void
    private var host: String { URL(string: origin)?.host ?? origin }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                SemnaMark(size: 34)
                Text(tr("consent.title", host)).font(.system(size: 19, weight: .medium, design: .serif)).fixedSize(horizontal: false, vertical: true)
            }
            Text(tr("consent.body")).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            if let certificateName {
                LabeledRow(label: tr("common.certificate"), value: certificateName)
            }
            Text(tr("consent.once")).font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            HStack {
                Spacer()
                Button(tr("consent.no")) { onAnswer(false) }.keyboardShortcut(.cancelAction).controlSize(.large)
                Button(tr("consent.yes")) { onAnswer(true) }.buttonStyle(.borderedProminent).keyboardShortcut(.defaultAction).controlSize(.large)
            }
        }
        .padding(22)
        .frame(width: 460)
        .fixedSize(horizontal: false, vertical: true)
        .background(Color.canvas)
    }
}

@MainActor
final class BrowserApprovalPresenter {
    static let shared = BrowserApprovalPresenter()
    private var panel: NSPanel?
    /// An unanswered request closes itself, so a forgotten prompt cannot be approved much later by accident.
    private static let timeoutSeconds: TimeInterval = 600
    private static let timeout: Duration = .seconds(600)

    /// On the screen the pointer is on, which is the one the user is looking at.
    private static func centerOnActiveScreen(_ panel: NSPanel) {
        let mouse = NSEvent.mouseLocation
        guard let screen = NSScreen.screens.first(where: { $0.frame.contains(mouse) }) ?? NSScreen.main else { return panel.center() }
        let area = screen.visibleFrame
        let size = panel.frame.size
        panel.setFrameOrigin(NSPoint(x: area.midX - size.width / 2, y: area.midY - size.height / 2))
    }

    #if DEBUG
    var debugPanel: NSPanel? { panel }
    var debugPanelState: String {
        guard let panel else { return "no panel" }
        return "visible=\(panel.isVisible) onActiveSpace=\(panel.isOnActiveSpace) key=\(panel.isKeyWindow) hidesOnDeactivate=\(panel.hidesOnDeactivate) level=\(panel.level.rawValue) nonactivating=\(panel.styleMask.contains(.nonactivatingPanel)) appActive=\(NSApp.isActive) occluded=\(!panel.occlusionState.contains(.visible)) firstResponder=\(panel.firstResponder.map { String(describing: type(of: $0)) } ?? "none")"
    }
    #endif

    func present(_ request: BrowserSignRequest) async throws -> Data {
        guard let model = BrowserLinkController.shared.modelReference else { throw SemnaError.refused("The request was cancelled.") }
        return try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Data, Error>) in
            var finished = false
            let finish: (Result<Data, Error>) -> Void = { [weak self] result in
                guard !finished else { return }
                finished = true
                self?.panel?.close()
                self?.panel = nil
                continuation.resume(with: result)
            }
            let deadline = Date().addingTimeInterval(Self.timeoutSeconds)
            let view = BrowserApprovalView(request: request, deadline: deadline, onFinish: finish).environment(model).environment(SiteIconStore.shared)
            // A PDF window has a page to show and can be resized. Otherwise the window fits exactly what it says.
            self.panel = Self.showPanel(view, size: NSSize(width: 960, height: 760), fitsContent: !request.isPDF) { finish(.failure(SemnaError.refused("The request was cancelled."))) }
            Task {
                try? await Task.sleep(for: Self.timeout)
                finish(.failure(SemnaError.refused("The request waited too long and was closed.")))
            }
        }
    }

    /// A window that appears over whatever you are doing, including your browser, without taking you out of it.
    static func showPanel<V: View>(_ view: V, size: NSSize, fitsContent: Bool = false, onClose: @escaping () -> Void) -> NSPanel {
        let host = NSHostingController(rootView: view)
        // Follows the content as it changes, so a warning or an error never pushes the buttons out of the window.
        if fitsContent { host.sizingOptions = [.preferredContentSize] }
        var style: NSWindow.StyleMask = [.titled, .closable, .nonactivatingPanel]
        if !fitsContent { style.insert(.resizable) }
        // Non-activating: it takes the keyboard for the PIN without pulling the user out of their browser, and
        // macOS allows that even though it stops background apps from taking focus. This must be set at creation.
        let panel = NSPanel(contentRect: NSRect(origin: .zero, size: size), styleMask: style, backing: .buffered, defer: false)
        panel.contentViewController = host
        let area = (NSScreen.screens.first { $0.frame.contains(NSEvent.mouseLocation) } ?? NSScreen.main)?.visibleFrame.size ?? size
        let wanted = fitsContent ? host.view.fittingSize : size
        panel.setContentSize(NSSize(width: min(wanted.width, area.width - 40), height: min(wanted.height, area.height - 40)))
        panel.title = "Semna"
        panel.level = .floating
        panel.isFloatingPanel = true
        // Panels hide by default whenever their app is not frontmost, which made requests invisible.
        panel.hidesOnDeactivate = false
        panel.becomesKeyOnlyIfNeeded = false
        panel.isReleasedWhenClosed = false
        // Follow the user to their current desktop, including a full screen browser.
        panel.collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary]
        centerOnActiveScreen(panel)
        let closer = PanelCloser(onClose: onClose)
        panel.delegate = closer
        objc_setAssociatedObject(panel, &closerKey, closer, .OBJC_ASSOCIATION_RETAIN)
        panel.orderFrontRegardless()
        panel.makeKey()
        NSSound(named: "Glass")?.play()
        // One bounce to draw the eye, because the window is already in front. A critical request would keep bouncing
        // until Semna became active, and this window deliberately never activates it, so it would never stop.
        closer.attentionRequest = NSApp.requestUserAttention(.informationalRequest)
        return panel
    }
    private static var closerKey = 0
}

private final class PanelCloser: NSObject, NSWindowDelegate {
    let onClose: () -> Void
    var attentionRequest = 0
    init(onClose: @escaping () -> Void) { self.onClose = onClose }
    func windowWillClose(_ notification: Notification) {
        if attentionRequest != 0 { NSApp.cancelUserAttentionRequest(attentionRequest) }
        onClose()
    }
}

struct BrowserApprovalView: View {
    let request: BrowserSignRequest
    var deadline: Date? = nil
    let onFinish: (Result<Data, Error>) -> Void
    @Environment(AppModel.self) private var model
    @State private var pin = ""
    @State private var error: String?
    @State private var working = false
    @State private var hint: AttemptsHint = .unknown
    @State private var timestampProblem = false
    @State private var warnings = BrowserSignWarnings()
    @State private var step: SigningStep?
    /// Parsed once, so the page and the stamp on it stay put while the view redraws.
    @State private var document: PDFDocument?
    /// Only when the user turned on stamps for website PDFs, and only for a PDF the site sent whole.
    @State private var stampOn = false
    @State private var stampPage = 0
    @State private var stampRect: CGRect = .zero
    @State private var remember = false
    @State private var hasSaved = false
    @State private var offeredSaved = false
    @FocusState private var focused: Bool

    private var choice: (token: TokenSnapshot, certificate: TokenCertificate)? {
        model.signingCertificates.first { $0.certificate.certificate.der == request.certificateDER }
    }
    private var stampAllowed: Bool { request.isPDF && document != nil && WebsiteStampPlacement.isEnabled }
    private var stampContent: StampContent {
        StampContent.make(certificate: choice?.certificate.certificate, reason: tr("stamp.reason.default"), location: "")
    }
    private var canSubmit: Bool { !working && choice != nil && (!pin.isEmpty || hasSaved) }

    var body: some View {
        HStack(spacing: 0) {
            if request.isPDF, let document {
                Group {
                    if stampAllowed {
                        StampPlacementView(document: document, content: stampContent, showStamp: stampOn, page: $stampPage, rect: $stampRect)
                    } else {
                        ApprovalPDFView(document: document)
                    }
                }
                .frame(minWidth: 380)
                Divider()
            }
            details.frame(width: request.isPDF ? 420 : 500)
        }
        .fixedSize(horizontal: false, vertical: !request.isPDF)
        .background(Color.panel)
        .tint(.inkFill)
        .onAppear(perform: prepare)
        .task {
            let r = request
            let log = BrowserLinkController.shared.activity
            warnings = await Task.detached { BrowserSigning.warnings(for: r, activity: log) }.value
        }
    }

    private func prepare() {
        focused = true
        if request.isPDF, document == nil, let d = PDFDocument(data: request.data) {
            document = d
            if WebsiteStampPlacement.isEnabled {
                stampOn = true
                (stampPage, stampRect) = WebsiteStampPlacement.initial(for: request.origin, in: d)
            }
        }
        #if DEBUG
        // Development: signs with this PIN at once, to exercise the whole flow without a keyboard.
        if let auto = ProcessInfo.processInfo.environment["SEMNA_AUTOPIN"], choice != nil {
            remember = ProcessInfo.processInfo.environment["SEMNA_AUTOREMEMBER"] != nil
            if let p = ProcessInfo.processInfo.environment["SEMNA_STAMP_AT"]?.split(separator: ",").compactMap({ Double($0) }), p.count == 3 {
                stampPage = Int(p[0]); stampRect.origin = CGPoint(x: p[1], y: p[2])
            }
            pin = auto
            DispatchQueue.main.async { sign() }
            return
        }
        #endif
        if let choice {
            hasSaved = SavedPIN.isSaved(choice.token, choice.certificate)
            if hasSaved, !offeredSaved {
                offeredSaved = true
                signSaved()
            }
        }
    }

    private var details: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Beside a PDF the height is fixed, so the facts scroll and the PIN and buttons always stay in view.
            if request.isPDF {
                ScrollView { facts.frame(maxWidth: .infinity, alignment: .leading) }
                Spacer(minLength: 0)
            } else {
                facts
            }
            footer
        }
        .padding(22)
    }

    private var facts: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 10) {
                SiteIconView(origin: request.origin, size: 34)
                Text(tr("approve.title", request.host)).font(.system(size: 20, weight: .medium, design: .serif)).fixedSize(horizontal: false, vertical: true)
            }
            Notice(tone: .caution, text: tr("approve.warning"))
            if let deadline {
                TimelineView(.periodic(from: .now, by: 1)) { context in
                    let left = max(0, Int(deadline.timeIntervalSince(context.date)))
                    Label(tr("approve.expires", String(format: "%d:%02d", left / 60, left % 60)), systemImage: "clock")
                        .font(.callout.monospacedDigit())
                        .foregroundStyle(left < 60 ? Color.danger : Color.secondary)
                }
            }
            if warnings.signedByYou {
                Notice(tone: .danger, text: tr("approve.alreadySigned"))
            } else if warnings.existingSignatures > 0 {
                Notice(tone: .info, text: tr("approve.hasSignatures", warnings.existingSignatures))
            }
            if let before = warnings.deliveredBefore {
                Notice(tone: .caution, text: tr("approve.deliveredBefore", Formatters.date(before, time: true)))
            }
            VStack(alignment: .leading, spacing: 6) {
                ApprovalRow(label: tr("approve.document"), value: request.isPDF ? "PDF" : tr("approve.data"))
                ApprovalRow(label: tr("verify.format"), value: request.signFormat.isEmpty ? "-" : request.signFormat)
                ApprovalRow(label: tr("sign.algorithm"), value: request.signingAlgorithm.name)
                ApprovalRow(label: tr("approve.size"), value: ByteCountFormatter.string(fromByteCount: Int64(request.data.count), countStyle: .file))
                if let c = choice { ApprovalRow(label: tr("common.certificate"), value: c.certificate.certificate.displayName) }
                ApprovalRow(label: tr("approve.fingerprint"), value: HashAlgorithm.sha256.hash(request.data).hex.prefix(16) + "…", mono: true)
            }
            if stampAllowed {
                VStack(alignment: .leading, spacing: 3) {
                    Toggle(tr("webstamp.show"), isOn: $stampOn).disabled(working)
                    if stampOn { Text(tr("webstamp.drag")).font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true) }
                }
            }
            if !request.isPDF {
                if request.data.count < 4096 { Notice(tone: .info, text: tr("approve.short")) }
                if request.usesLegacySHA1 { Notice(tone: .caution, text: tr("approve.sha1")) }
                if let text = String(data: request.data.prefix(4000), encoding: .utf8), !text.isEmpty {
                    SectionLabel(text: tr("approve.text"))
                    Group {
                        // Short text sits in a box its own size. Only long text needs to scroll.
                        if text.count <= 240 {
                            Text(text).font(.system(.caption, design: .monospaced)).textSelection(.enabled).fixedSize(horizontal: false, vertical: true)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        } else {
                            ScrollView { Text(text).font(.system(.caption, design: .monospaced)).textSelection(.enabled).frame(maxWidth: .infinity, alignment: .leading) }
                                .frame(height: 130)
                        }
                    }
                    .padding(8)
                    .background(Color.canvas, in: RoundedRectangle(cornerRadius: 8))
                } else {
                    Notice(tone: .info, text: tr("approve.notPDF"))
                }
            }
        }
    }

    private var footer: some View {
        VStack(alignment: .leading, spacing: 12) {
            if choice == nil { Notice(tone: .danger, text: SemnaError.tokenRemoved.message) }
            SecureField(tr("pin.placeholder"), text: $pin)
                .textFieldStyle(.roundedBorder)
                .controlSize(.large)
                .focused($focused)
                .disabled(working || choice == nil)
                .onSubmit { sign() }
            if hint == .finalTry || choice?.token.pinFinalTry == true { Notice(tone: .caution, text: tr("pin.final")) }
            else if hint == .low || choice?.token.pinCountLow == true { Notice(tone: .caution, text: tr("pin.low")) }
            if let error { Notice(tone: .danger, text: error) }
            if timestampProblem { Text(tr("sign.tsFailed")).font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true) }
            if let choice {
                if hasSaved {
                    HStack(alignment: .firstTextBaseline) {
                        Text(tr("pin.saved.ready")).font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: 8)
                        SavedPINButton { signSaved() }.disabled(working)
                    }
                } else if SavedPIN.canRemember(choice.token) {
                    RememberPINToggle(isOn: $remember).disabled(working)
                }
            }
            HStack {
                if working { SigningStepLabel(step: step) }
                Spacer()
                Button(tr("common.cancel"), role: .cancel) { onFinish(.failure(SemnaError.refused("The request was cancelled."))) }
                    .keyboardShortcut(.cancelAction)
                    .disabled(working)
                if timestampProblem {
                    Button(tr("sign.noTimestamp")) { sign(skipTimestamp: true) }.disabled(!canSubmit)
                }
                Button(tr("approve.sign")) { sign() }
                    .keyboardShortcut(.defaultAction)
                    .buttonStyle(.borderedProminent)
                    .disabled(timestampProblem ? !canSubmit : (pin.isEmpty || working || choice == nil))
            }
        }
    }

    /// Typed PIN when there is one, otherwise the saved PIN.
    private func sign(skipTimestamp: Bool = false) {
        guard choice != nil, !working else { return }
        if pin.isEmpty {
            if hasSaved { signSaved(skipTimestamp: skipTimestamp) }
            return
        }
        let secret = Data(pin.utf8)
        pin = ""
        run(secret, saved: false, skipTimestamp: skipTimestamp)
    }

    private func signSaved(skipTimestamp: Bool = false) {
        guard let choice, !working else { return }
        working = true
        Task {
            let secret = await SavedPIN.load(choice.token, choice.certificate)
            working = false
            if let secret { run(secret, saved: true, skipTimestamp: skipTimestamp) } else { focused = true }
        }
    }

    private func run(_ pinData: Data, saved: Bool, skipTimestamp: Bool) {
        guard let choice else { return }
        var secret = pinData
        working = true
        error = nil
        step = nil
        let manager = model.manager
        let ref = model.ref(choice.token, choice.certificate)
        let store = model.trustStore
        let request = self.request
        let log = model.makeLogger()
        let server = request.wantsTimestamp && !skipTimestamp ? UserDefaults.standard.timestampServer : nil
        let reason = tr("stamp.reason.default")
        let stamp = stampAllowed && stampOn ? WebsiteStamp(pageIndex: stampPage, rect: stampRect, content: stampContent) : nil
        let keep = remember && !saved, token = choice.token, certificate = choice.certificate
        let report: SigningProgress = { s in
            #if DEBUG
            if ProcessInfo.processInfo.environment["SEMNA_PRINT_STEPS"] != nil { fputs("step \(s.rawValue)\n", stderr) }
            #endif
            Task { @MainActor in step = s }
        }
        Task {
            let outcome: (Result<Data, Error>, savedOK: Bool?) = await Task.detached(priority: .userInitiated) {
                defer { secret.wipe() }
                var savedOK: Bool?
                let result = Result {
                    try manager.verifyPIN(ref, pin: secret, progress: report)
                    if keep { savedOK = SavedPIN.save(secret, token: token, certificate: certificate) }
                    let signer = try manager.signer(for: ref, pin: secret)
                    let output = try BrowserSigning.sign(request, signer: signer, chain: store.chain(for: signer.certificate), timestampServer: server, reason: reason,
                                                         stamp: stamp, progress: report)
                    log(SignatureRecord(documentName: request.host, output: nil, outputData: output, format: request.signFormat.isEmpty ? (request.isPDF ? "PAdES" : "XAdES") : request.signFormat, algorithm: request.signingAlgorithm.name, timestamped: server != nil, certificate: signer.certificate, origin: request.origin))
                    return output
                }
                return (result, savedOK)
            }.value
            working = false
            step = nil
            if outcome.savedOK == true { hasSaved = true; remember = false }
            switch outcome.0 {
            case .success:
                if let stamp { WebsiteStampPlacement.remember(origin: request.origin, page: stamp.pageIndex, rect: stamp.rect) }
                onFinish(outcome.0)
            case .failure(let e) where saved && SavedPIN.refusesPIN(e):
                // Never tried again: the token counts every wrong attempt.
                SavedPIN.store.delete(SavedPIN.key(token, certificate))
                hasSaved = false
                if case SemnaError.pinLocked = e { onFinish(.failure(e)); return }
                if case SemnaError.wrongPIN(let left) = e { hint = left }
                error = tr("pin.savedWrong")
                focused = true
            case .failure(SemnaError.wrongPIN(let left)):
                hint = left
                error = tr("pin.wrong")
                focused = true
            case .failure(let e):
                if case SemnaError.timestampFailed = e { timestampProblem = true; focused = true }
                if case SemnaError.pinLocked = e { onFinish(.failure(e)); return }
                error = e.message
            }
            await model.refresh()
        }
    }
}

private struct ApprovalRow: View {
    let label: String
    let value: String
    var mono = false
    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(label).foregroundStyle(.secondary).frame(width: 110, alignment: .leading)
            Text(value).font(mono ? .system(.callout, design: .monospaced) : .body).lineLimit(2)
            Spacer(minLength: 0)
        }
    }
}

private struct ApprovalPDFView: NSViewRepresentable {
    let document: PDFDocument
    func makeNSView(context: Context) -> PDFView {
        let v = PDFView()
        v.document = document
        v.autoScales = true
        v.displayMode = .singlePageContinuous
        return v
    }
    func updateNSView(_ v: PDFView, context: Context) {}
}
