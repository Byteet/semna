import SemnaCore
import SwiftUI

@main
struct SemnaApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    // Always open the window at launch. A remembered "no window" would look as if the app had failed to start,
    // and the scene's own restoration setting does not override it.
    private static let registerDefaults: Void = {
        UserDefaults.standard.register(defaults: ["ApplePersistenceIgnoreState": true, "NSQuitAlwaysKeepsWindows": false])
    }()
    @State private var model: AppModel = {
        _ = registerDefaults
        return AppModel.shared
    }()
    @State private var link = BrowserLinkController.shared
    @State private var updates = UpdateController.shared
    @State private var launcher = TokenLauncherController.shared
    @State private var siteIcons = SiteIconStore.shared

    var body: some Scene {
        Window("Semna", id: "main") {
            RootView()
                .environment(model)
                .environment(link)
                .environment(updates)
                .environment(siteIcons)
                .frame(minWidth: 940, minHeight: 620)
                .keepsWindowOpener()
                .task {
                    #if DEBUG
                    if ProcessInfo.processInfo.environment["SEMNA_PRINT_DRIVERS"] != nil {
                        // States only, so this reports on driver loading without showing what is on a token.
                        await model.refresh()
                        for d in model.drivers { print("driver \(d.file) state=\(d.state) source=\(d.source?.rawValue ?? "-") cryptoki=\(d.cryptoki ?? "-") refused=\(d.refused)") }
                        print("tokens=\(model.tokens.count)")
                        exit(0)
                    }
                    DebugSnapshot.runIfRequested()
                    if ProcessInfo.processInfo.environment["SEMNA_SHOW"] == "panel", let path = ProcessInfo.processInfo.environment["SEMNA_APPROVE_FILE"] {
                        // Reproduces a website request arriving while Semna is in the background.
                        NSApp.windows.forEach { $0.orderOut(nil) }
                        NSApp.deactivate()
                        NSWorkspace.shared.runningApplications.first { $0.bundleIdentifier == "com.apple.finder" }?.activate()
                        try? await Task.sleep(for: .seconds(2))
                        if let data = try? Data(contentsOf: URL(fileURLWithPath: path)), let der = model.signingCertificates.first?.certificate.certificate.der {
                            let front = NSWorkspace.shared.frontmostApplication?.localizedName ?? "?"
                            Task { @MainActor in
                                let result: Result<Data, Error>
                                do { result = .success(try await BrowserApprovalPresenter.shared.present(BrowserSignRequest(origin: "https://business-sso.maib.md", data: data, contentType: "", signFormat: ProcessInfo.processInfo.environment["SEMNA_APPROVE_FORMAT"] ?? "XAdES-T", signatureType: "Embedded", certificateDER: der, requestedAlgorithm: ProcessInfo.processInfo.environment["SEMNA_APPROVE_ALG"] ?? ""))) } catch { result = .failure(error) }
                                // With SEMNA_AUTOPIN: keeps what the website would receive.
                                if let out = ProcessInfo.processInfo.environment["SEMNA_APPROVE_OUT"] {
                                    switch result {
                                    case .success(let signed): try? signed.write(to: URL(fileURLWithPath: out)); print("signed \(signed.count) bytes")
                                    case .failure(let e): print("failed \(e)")
                                    }
                                    exit(0)
                                }
                            }
                            if ProcessInfo.processInfo.environment["SEMNA_APPROVE_OUT"] != nil { return }
                            try? await Task.sleep(for: .seconds(2))
                            if let path = ProcessInfo.processInfo.environment["SEMNA_SNAPSHOT"], let view = BrowserApprovalPresenter.shared.debugPanel?.contentView {
                                DebugSnapshot.capture(view, to: path)
                            }
                            print("frontBefore=\(front) frontAfter=\(NSWorkspace.shared.frontmostApplication?.localizedName ?? "?") \(BrowserApprovalPresenter.shared.debugPanelState)")
                        } else { print("no token or file") }
                        exit(0)
                    }
                    if let to = ProcessInfo.processInfo.environment["SEMNA_SWITCH_TO"] {
                        try? await Task.sleep(for: .seconds(1.5))
                        model.language = to
                    }
                    if ProcessInfo.processInfo.environment["SEMNA_SHOW"] == "pin" {
                        try? await Task.sleep(for: .seconds(1))
                        if let c = model.signingCertificates.first {
                            model.pinRequest = PINRequest(token: c.token, certificate: c.certificate) { _ in }
                        }
                    }
                    #endif
                }
        }
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 1120, height: 760)
        .commands { CommandGroup(replacing: .newItem) {} }

        Settings {
            SettingsView().environment(model).environment(link).environment(updates).environment(launcher).environment(siteIcons)
        }

        MenuBarExtra {
            MenuBarContent().environment(model).environment(link).environment(updates)
        } label: {
            Image(systemName: model.token == nil ? "key.slash" : "key.card.fill")
        }
    }
}

/// Receives files from Finder and the Dock. macOS delivers them here as one list, which batch signing needs.
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var handler: (([URL]) -> Void)?
    private var waiting: [URL] = []

    /// Websites can only reach Semna while it runs, so closing the window leaves it in the menu bar.
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }

    /// Quitting must feel instant. The windows go at once, the token drivers are shut down off the main thread with a
    /// time limit, and then the process ends without running the drivers' own exit cleanup, because one of them
    /// (libcastle) sleeps there for several seconds. Everything Semna keeps is already written to disk by then.
    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        NSApp.windows.forEach { $0.orderOut(nil) }
        let manager = AppModel.shared.manager
        #if DEBUG
        let started = Date()
        #endif
        DispatchQueue.global(qos: .userInitiated).async {
            let done = DispatchSemaphore(value: 0)
            Thread.detachNewThread {
                manager.shutdown()
                done.signal()
            }
            _ = done.wait(timeout: .now() + 3)
            // Ended from here, because while a quit is pending AppKit runs a loop mode that never gets to work queued
            // for the main thread.
            #if DEBUG
            if ProcessInfo.processInfo.environment["SEMNA_QUIT_AFTER"] != nil {
                fputs("quit: drivers shut down in \(Int(Date().timeIntervalSince(started) * 1000)) ms\n", stderr)
            }
            #endif
            UserDefaults.standard.synchronize()
            _exit(0)
        }
        return .terminateLater
    }

    /// Starts everything once at launch. This must not wait for the window, because at login there may not be one
    /// and websites still need to reach Semna, and reopening the window must not restart any of it.
    func applicationDidFinishLaunching(_ notification: Notification) {
        let model = AppModel.shared, link = BrowserLinkController.shared
        connect { SystemRouter.open($0, model: model) }
        SystemRouter.start(model)
        model.startPolling()
        link.connect(model)
        UpdateController.shared.start()
        TokenLauncherController.shared.sync()
        Task { @MainActor in
            while !Task.isCancelled {
                link.refreshEvents()
                try? await Task.sleep(for: .seconds(3))
            }
        }
        #if DEBUG
        // Measures quitting: asks the app to quit after a delay, as Command-Q would.
        if let delay = ProcessInfo.processInfo.environment["SEMNA_QUIT_AFTER"].flatMap(Double.init) {
            Task { @MainActor in
                try? await Task.sleep(for: .seconds(delay))
                fputs("quit: requested at \(Date().timeIntervalSince1970)\n", stderr)
                NSApp.terminate(nil)
            }
        }
        if ProcessInfo.processInfo.environment["SEMNA_PRINT_STARTUP"] != nil {
            fputs("startup: connected=\(link.modelReference != nil) windows=\(NSApp.windows.filter(\.isVisible).count)\n", stderr)
            exit(0)
        }
        #endif
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        NSApp.activate()
        if let handler { handler(urls) } else { waiting += urls }
    }

    /// Files opened at launch arrive before the window exists, so they wait until it does.
    func connect(_ handler: @escaping ([URL]) -> Void) {
        self.handler = handler
        if !waiting.isEmpty {
            handler(waiting)
            waiting = []
        }
    }
}

struct MenuBarContent: View {
    @Environment(AppModel.self) private var model
    @Environment(BrowserLinkController.self) private var link
    @Environment(UpdateController.self) private var updates
    @Environment(\.openWindow) private var openWindow
    var body: some View {
        if let title = updates.title {
            Button(title + "…") { updates.openDownload() }
            Divider()
        }
        if let t = model.token {
            Text(t.certificates.first?.certificate.displayName ?? t.label)
            Text(t.pinLocked ? tr("status.locked") : tr("status.connected"))
        } else {
            Text(tr("status.none"))
        }
        if link.isListening { Text(tr("menu.link.on")) }
        Divider()
        Button(tr("menu.open")) {
            NSApp.activate()
            openWindow(id: "main")
        }
        Button(tr("menu.quit")) { NSApp.terminate(nil) }
    }
}

struct RootView: View {
    @Environment(AppModel.self) private var model
    var body: some View {
        @Bindable var model = model
        NavigationSplitView {
            Sidebar()
                .navigationSplitViewColumnWidth(min: 210, ideal: 230, max: 270)
        } detail: {
            Group {
                #if DEBUG
                if ProcessInfo.processInfo.environment["SEMNA_SHOW"] == "drivers" {
                    DriverSettings()
                } else if ProcessInfo.processInfo.environment["SEMNA_SHOW"] == "general" {
                    GeneralSettings().environment(TokenLauncherController.shared)
                } else if ProcessInfo.processInfo.environment["SEMNA_SHOW"] == "signing" {
                    SigningSettings()
                } else if ProcessInfo.processInfo.environment["SEMNA_SHOW"] == "pins" {
                    SavedPINSettings()
                } else if ProcessInfo.processInfo.environment["SEMNA_SHOW"] == "browser" {
                    BrowserSettings().onAppear {
                        switch ProcessInfo.processInfo.environment["SEMNA_LINK_STATE"] {
                        case "trust": BrowserLinkController.shared.status = .needsTrust
                        case "busy": BrowserLinkController.shared.status = .portBusy
                        default: BrowserLinkController.shared.status = .on
                        }
                    }
                } else if ProcessInfo.processInfo.environment["SEMNA_SHOW"] == "approve", let path = ProcessInfo.processInfo.environment["SEMNA_APPROVE_FILE"],
                          let data = try? Data(contentsOf: URL(fileURLWithPath: path)), let der = model.signingCertificates.first?.certificate.certificate.der {
                    BrowserApprovalView(request: BrowserSignRequest(origin: "https://msign.gov.md", data: data, contentType: "pdf", signFormat: "PAdES-T", signatureType: "", certificateDER: der)) { _ in }
                } else if ProcessInfo.processInfo.environment["SEMNA_SHOW"] == "blocked" {
                    Form { BlockedSitesSection() }.formStyle(.grouped)
                } else if ProcessInfo.processInfo.environment["SEMNA_SHOW"] == "consent" {
                    BrowserConsentView(origin: "https://msign.gov.md", certificateName: model.signingCertificates.first?.certificate.certificate.displayName) { _ in }
                } else if ProcessInfo.processInfo.environment["SEMNA_SHOW"] == "langmenu" {
                    LanguageList { _ in }.background(Color.panel, in: RoundedRectangle(cornerRadius: 10)).frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    detail
                }
                #else
                detail
                #endif
            }
            .background(Color.canvas)
        }
        .tint(.inkFill)
        .sheet(item: $model.pinRequest) { PINSheet(request: $0) }
    }

    @ViewBuilder
    private var detail: some View {
        switch model.section {
        case .token: TokenView()
        case .sign: SignView()
        case .verify: VerifyView()
        case .history: HistoryView()
        case .protect: ProtectView()
        case .shred: ShredView()
        case .websites: WebsitesView()
        }
    }
}

struct Sidebar: View {
    @Environment(AppModel.self) private var model
    @Environment(BrowserLinkController.self) private var link
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 10) {
                SemnaMark(size: 30)
                Text("Semna").font(.system(size: 22, weight: .medium, design: .serif))
                Spacer(minLength: 4)
                LanguageChip()
            }
            .padding(.leading, 18)
            .padding(.trailing, 12)
            .padding(.top, 14)
            .padding(.bottom, 16)
            VStack(spacing: 2) {
                ForEach(Array(AppSection.allCases.enumerated()), id: \.element) { index, s in
                    SidebarRow(section: s, selected: model.section == s, badge: s == .websites ? link.unseenProblems : 0) { model.section = s }
                        .keyboardShortcut(KeyEquivalent(Character("\(index + 1)")), modifiers: .command)
                }
            }
            .padding(.horizontal, 10)
            Spacer()
            UpdateBanner().padding(.horizontal, 12).padding(.bottom, -4)
            TokenStatusPill().padding(12)
        }
        .background(Color.sidebarFill)
    }
}

/// The language chip beside the wordmark. Shows the current code and opens a short list of native names.
struct LanguageChip: View {
    @Environment(AppModel.self) private var model
    @State private var open = false
    @State private var hovering = false

    var body: some View {
        Button { open.toggle() } label: {
            HStack(spacing: 3) {
                Text(Lang.current.rawValue.uppercased())
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                Image(systemName: "chevron.down")
                    .font(.system(size: 7, weight: .bold))
                    .rotationEffect(.degrees(open ? 180 : 0))
            }
            .foregroundStyle(Color.sidebarText)
            .padding(.horizontal, 8)
            .frame(height: 22)
            .background(hovering || open ? Color.sidebarText.opacity(0.10) : Color.panel, in: Capsule())
            .overlay(Capsule().strokeBorder(Color.hairline))
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .animation(.easeOut(duration: 0.12), value: open)
        .animation(.easeOut(duration: 0.12), value: hovering)
        .help(tr("settings.language"))
        .accessibilityLabel(tr("settings.language"))
        .accessibilityValue(Lang.current.label)
        .popover(isPresented: $open, arrowEdge: .bottom) {
            LanguageList { code in
                model.language = code
                open = false
            }
        }
    }
}

struct LanguageList: View {
    let onSelect: (String) -> Void
    var body: some View {
        VStack(spacing: 2) {
            ForEach(Lang.allCases) { LanguageRow(language: $0, selected: $0 == Lang.current) { onSelect($0) } }
        }
        .padding(6)
        .frame(width: 186)
    }
}

private struct LanguageRow: View {
    let language: Lang
    let selected: Bool
    let onSelect: (String) -> Void
    @State private var hovering = false
    var body: some View {
        Button { onSelect(language.rawValue) } label: {
            HStack(spacing: 10) {
                Text(language.rawValue.uppercased())
                    .font(.system(size: 10, weight: .bold, design: .rounded))
                    .foregroundStyle(selected ? Color.white : Color.ink)
                    .frame(width: 26, height: 20)
                    .background(selected ? Color.inkFill : Color.ink.opacity(0.09), in: RoundedRectangle(cornerRadius: 5, style: .continuous))
                Text(language.label).font(.body.weight(selected ? .medium : .regular))
                Spacer(minLength: 0)
                if selected {
                    Image(systemName: "checkmark").font(.system(size: 11, weight: .semibold)).foregroundStyle(Color.ink)
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
            .background(hovering ? Color.ink.opacity(0.07) : .clear, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

struct SidebarRow: View {
    let section: AppSection
    let selected: Bool
    var badge = 0
    let action: () -> Void
    @State private var hovering = false
    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: section.symbol)
                    .font(.system(size: 15))
                    .frame(width: 24)
                Text(section.title)
                Spacer(minLength: 0)
                if badge > 0 {
                    Text("\(badge)")
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 6)
                        .frame(minWidth: 18, minHeight: 18)
                        .background(Color.danger, in: Capsule())
                        .accessibilityLabel(tr("activity.title"))
                }
            }
            .foregroundStyle(selected ? Color.white : Color.sidebarText)
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(selected ? Color.inkFill : (hovering ? Color.sidebarText.opacity(0.08) : .clear),
                        in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

struct TokenStatusPill: View {
    @Environment(AppModel.self) private var model
    var body: some View {
        Button {
            model.section = .token
        } label: {
            HStack(spacing: 10) {
                Circle().fill(color).frame(width: 9, height: 9)
                    .overlay(Circle().stroke(color.opacity(0.3), lineWidth: 4))
                VStack(alignment: .leading, spacing: 1) {
                    Text(title).font(.callout.weight(.medium)).foregroundStyle(Color.sidebarText).lineLimit(1)
                    Text(subtitle).font(.caption).foregroundStyle(Color.sidebarText.opacity(0.65)).lineLimit(1)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .background(Color.panel, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Color.hairline))
    }
    private var color: Color {
        guard let t = model.token else { return .secondary }
        return t.pinLocked ? .danger : .good
    }
    private var title: String {
        model.token?.certificates.first?.certificate.displayName ?? model.token?.label ?? tr("status.none")
    }
    private var subtitle: String {
        guard let t = model.token else { return tr("token.empty.title") }
        return t.pinLocked ? tr("status.locked") : tr("status.connected")
    }
}

#if DEBUG
import PDFKit

/// Development aid: renders the main window to a PNG, for checking UI without Screen Recording access.
enum DebugSnapshot {
    @MainActor static func runIfRequested() {
        guard let path = ProcessInfo.processInfo.environment["SEMNA_SNAPSHOT"], ProcessInfo.processInfo.environment["SEMNA_SHOW"] != "panel" else { return }
        let wantsDark = ProcessInfo.processInfo.environment["SEMNA_APPEARANCE"] == "dark"
        NSApp.appearance = NSAppearance(named: wantsDark ? .darkAqua : .aqua)
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(3))
            guard let main = NSApp.windows.first(where: { $0.isVisible && $0.contentView != nil }),
                  let view = (main.attachedSheet ?? main).contentView,
                  let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { return }
            view.cacheDisplay(in: view.bounds, to: rep)
            DebugSnapshot.drawPDFViews(in: view, onto: rep)
            try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path))
            exit(0)
        }
    }

    @MainActor static func capture(_ view: NSView, to path: String) {
        guard let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { return }
        view.cacheDisplay(in: view.bounds, to: rep)
        drawPDFViews(in: view, onto: rep)
        try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path))
    }

    /// PDFView draws through tiled layers that cacheDisplay misses, so its visible page is painted in by hand.
    @MainActor private static func drawPDFViews(in root: NSView, onto rep: NSBitmapImageRep) {
        func find(_ v: NSView) -> PDFView? {
            if let p = v as? PDFView { return p }
            for c in v.subviews { if let f = find(c) { return f } }
            return nil
        }
        guard let pdf = find(root), let page = pdf.currentPage, let ctx = NSGraphicsContext(bitmapImageRep: rep) else { return }
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = ctx
        let frame = pdf.convert(pdf.bounds, to: root)
        let box = page.bounds(for: .mediaBox)
        let scale = min((frame.width - 24) / box.width, (frame.height - 24) / box.height)
        let origin = CGPoint(x: frame.midX - box.width * scale / 2, y: frame.midY - box.height * scale / 2)
        let cg = ctx.cgContext
        cg.setFillColor(CGColor(gray: 0.85, alpha: 1))
        cg.fill(frame)
        cg.translateBy(x: origin.x, y: origin.y)
        cg.scaleBy(x: scale, y: scale)
        cg.setFillColor(.white)
        cg.fill(box)
        page.draw(with: .mediaBox, to: cg)
        NSGraphicsContext.restoreGraphicsState()
    }
}
#endif
