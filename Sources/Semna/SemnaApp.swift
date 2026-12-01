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
                .frame(minWidth: 720, minHeight: 560)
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
        .windowToolbarStyle(.unified(showsTitle: false))
        .defaultSize(width: 1180, height: 780)
        // First launch: centred on the screen, not wherever macOS cascades a new window. Later launches restore
        // the place the person left it.
        .defaultPosition(.center)
        .commands {
            CommandGroup(replacing: .newItem) {}
            NavigationCommands(model: model)
        }

        Settings {
            SettingsView().environment(model).environment(link).environment(updates).environment(launcher).environment(siteIcons)
        }
        .defaultPosition(.center)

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
        QADriver.start()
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
        Picker(tr("settings.language"), selection: Binding(get: { model.language }, set: { model.language = $0 })) {
            ForEach(Lang.allCases) { Text($0.label).tag($0.rawValue) }
        }
        Divider()
        Button(tr("menu.open")) {
            NSApp.activate()
            openWindow(id: "main")
        }
        Button(tr("menu.quit")) { AppQuit.now() }
    }
}

/// Quitting from the menu bar item. AppKit ignores a quit request while a window shows a sheet (the PIN sheet, a
/// confirmation), and from the menu bar there is no sheet in sight to explain why nothing happened, so the sheets are
/// closed first. A signature still running is cut off like any quit; the signed file is written in one step, so no
/// half-written file is left behind.
enum AppQuit {
    @MainActor static func now() {
        AppModel.shared.pinRequest = nil
        AppModel.shared.tokenSheet = nil
        for window in NSApp.windows { if let sheet = window.attachedSheet { window.endSheet(sheet) } }
        DispatchQueue.main.async { NSApp.terminate(nil) }
    }
}

struct RootView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var body: some View {
        @Bindable var model = model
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
            } else if ProcessInfo.processInfo.environment["SEMNA_SHOW"] == "approve", let path = ProcessInfo.processInfo.environment["SEMNA_APPROVE_FILE"],
                      let data = try? Data(contentsOf: URL(fileURLWithPath: path)), let der = model.signingCertificates.first?.certificate.certificate.der {
                BrowserApprovalView(request: BrowserSignRequest(origin: "https://msign.gov.md", data: data, contentType: "pdf", signFormat: "PAdES-T", signatureType: "", certificateDER: der)) { _ in }
            } else if ProcessInfo.processInfo.environment["SEMNA_SHOW"] == "consent" {
                BrowserConsentView(origin: "https://msign.gov.md", certificateName: model.signingCertificates.first?.certificate.certificate.displayName) { _ in }
            } else {
                screen
            }
            #else
            screen
            #endif
        }
        .modeBarOverlay()
        .background(Color.canvas)
        .modifier(TokenDrawer())
        .toolbar { MainToolbar() }
        .toolbarRole(.editor)
        .modifier(WindowBackground())
        .tint(.inkFill)
        .sheet(item: $model.pinRequest) { PINSheet(request: $0) }
        .sheet(item: $model.tokenSheet) { sheet in
            switch sheet {
            case .pin(let mode):
                if let token = model.token {
                    PINChangeSheet(mode: mode, token: token) {
                        model.tokenMessage = mode == .change ? tr("pin.changed") : (mode == .unblock ? tr("pin.unblocked") : tr("puk.changed"))
                        model.tokenPanelOpen = true
                    }
                } else {
                    // The token was unplugged while the sheet was opening or open: an empty sheet would have no way out.
                    Color.clear.frame(width: 1, height: 1).onAppear { model.tokenSheet = nil }
                }
            case .certificate(let c): CertificateSheet(certificate: c)
            }
        }
        .onChange(of: model.section) {
            // Moving to another screen closes the drawer, so it never hides the screen that was asked for.
            model.tokenPanelOpen = false
        }
    }

    /// The screen for the section. Every screen keeps its heading, cloth and mode bar in the same place, so a mode
    /// change is a short crossfade of what is inside them, not a reflow (none with Reduce Motion).
    private var screen: some View {
        ZStack {
            switch model.section {
            case .sign: SignView().transition(.opacity)
            case .verify: VerifyView().transition(.opacity)
            case .history: HistoryView().transition(.opacity)
            case .protect: ProtectView().transition(.opacity)
            case .shred: ShredView().transition(.opacity)
            case .websites: WebsitesView().transition(.opacity)
            }
        }
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.18), value: model.section)
    }
}

/// The linen ground under the toolbar too, so the window reads as one piece of cloth. From macOS 26 the
/// toolbar is the system's glass over that linen; before, the toolbar is painted linen itself.
private struct WindowBackground: ViewModifier {
    func body(content: Content) -> some View {
        if #available(macOS 26, *) {
            content.containerBackground(Color.canvas, for: .window)
        } else {
            content
                .containerBackground(Color.canvas, for: .window)
                .toolbarBackground(Color.canvas, for: .windowToolbar)
        }
    }
}

/// The window toolbar: the mark and wordmark on the left, the token chip and the tools on the right. The four modes
/// are not here: they float at the foot of the canvas (ModeBar), so the toolbar's middle stays empty and calm.
struct MainToolbar: ToolbarContent {
    var body: some ToolbarContent {
        if #available(macOS 26, *) {
            // Grouped as "Landmarks: Refining the system provided Liquid Glass effect in toolbars" shows: a flexible
            // ToolbarSpacer pushes the controls to the trailing edge, a fixed one keeps the token chip and the tools
            // in glass of their own. The wordmark is not a control, so it gets no glass (sharedBackgroundVisibility).
            ToolbarItem(placement: .navigation) { Wordmark() }
                .sharedBackgroundVisibility(.hidden)
            ToolbarSpacer(.flexible)
            ToolbarItem { TokenChip() }
            ToolbarSpacer(.fixed)
            ToolbarItem { ToolsMenu() }
        } else {
            // There is no ToolbarSpacer before macOS 26. An empty centred item is what makes the toolbar put the
            // items after it at the trailing edge (primaryAction alone would sit at the leading edge, after the mark).
            ToolbarItem(placement: .navigation) { Wordmark() }
            ToolbarItem(placement: .principal) { Color.clear.frame(width: 1, height: 1).accessibilityHidden(true) }
            ToolbarItem(placement: .primaryAction) { TokenChip() }
            ToolbarItem(placement: .primaryAction) { ToolsMenu() }
        }
    }
}

private struct Wordmark: View {
    var body: some View {
        HStack(spacing: 8) {
            SemnaMark(size: 22)
            Text("Semna").font(.system(size: 17, weight: .medium, design: .serif)).foregroundStyle(Color.ink)
        }
        .padding(.horizontal, 6)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Semna")
        .accessibilityAddTraits(.isHeader)
    }
}

/// Instrumente: the tools that are not part of everyday signing.
struct ToolsMenu: View {
    @Environment(AppModel.self) private var model
    @Environment(\.openSettings) private var openSettings
    var body: some View {
        Menu {
            ForEach(AppSection.tools) { s in
                Button { model.section = s } label: { Label(tr("layout.tool.\(s.rawValue)"), systemImage: s.symbol) }
            }
            Divider()
            Button {
                UserDefaults.standard.set(SettingsTab.drivers.rawValue, forKey: SettingsTab.key)
                openSettings()
            } label: { Label(tr("layout.tool.drivers"), systemImage: "cpu") }
        } label: {
            Label(tr("layout.tools"), systemImage: "wrench.and.screwdriver")
                .labelStyle(.titleAndIcon)
        }
        .menuIndicator(.visible)
        .fixedSize()
        .help(tr("layout.tools.help"))
    }
}

/// The View menu entries for the modes and tools, with Command-1 to Command-6.
struct NavigationCommands: Commands {
    let model: AppModel
    var body: some Commands {
        CommandGroup(before: .toolbar) {
            ForEach(Array((AppSection.modes + AppSection.tools).enumerated()), id: \.element) { index, s in
                Button(AppSection.tools.contains(s) ? tr("layout.tool.\(s.rawValue)") : s.title) { model.section = s }
                    .keyboardShortcut(KeyEquivalent(Character("\(index + 1)")), modifiers: .command)
            }
            Button(tr("layout.token.show")) { model.tokenPanelOpen = true }
                .keyboardShortcut("t", modifiers: [.command, .shift])
            Divider()
        }
    }
}

#if DEBUG
import PDFKit

/// Development aid: renders the main window to a PNG, for checking UI without Screen Recording access.
enum DebugSnapshot {
    @MainActor static func runIfRequested() {
        let env = ProcessInfo.processInfo.environment
        guard let path = env["SEMNA_SNAPSHOT"], env["SEMNA_SHOW"] != "panel" else { return }
        let wantsDark = env["SEMNA_APPEARANCE"] == "dark"
        NSApp.appearance = NSAppearance(named: wantsDark ? .darkAqua : .aqua)
        if let step = env["SEMNA_FAKE_STEP"].flatMap(SigningStep.init(rawValue:)) { AppModel.shared.signStep = step }
        switch env["SEMNA_LINK_STATE"] {
        case "trust": BrowserLinkController.shared.status = .needsTrust
        case "busy": BrowserLinkController.shared.status = .portBusy
        case "on": BrowserLinkController.shared.status = .on
        default: break
        }
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(0.6))
            if let main = NSApp.windows.first(where: { $0.identifier?.rawValue.hasPrefix("main") == true }) {
                if let size = env["SEMNA_WINDOW_SIZE"]?.split(separator: "x").compactMap({ Double($0) }), size.count == 2 {
                    var frame = main.frame
                    frame.origin.y += frame.height - size[1]
                    frame.size = CGSize(width: size[0], height: size[1])
                    main.setFrame(frame, display: true)
                }
                main.makeKeyAndOrderFront(nil)
                DebugSnapshot.bringForward()
            }
            if env["SEMNA_SECTION"] == "token" {
                try? await Task.sleep(for: .seconds(1))
                AppModel.shared.tokenPanelOpen = true
            }
            // Scrolls the canvas by this many points, so content passes under the mode bar's glass.
            if let distance = env["SEMNA_DEBUG_SCROLL"].flatMap(Double.init) {
                try? await Task.sleep(for: .seconds(1.2))
                await scrollCanvas(by: distance, over: 1.2)
            }
            // A short tour for a screen recording: scroll down and back, then visit each mode.
            if env["SEMNA_DEBUG_TOUR"] != nil {
                try? await Task.sleep(for: .seconds(1.5))
                await scrollCanvas(by: 520, over: 2.5)
                try? await Task.sleep(for: .seconds(0.6))
                await scrollCanvas(by: -260, over: 1.5)
                for s in [AppSection.verify, .history, .websites, .history, .sign] {
                    try? await Task.sleep(for: .seconds(1.3))
                    AppModel.shared.section = s
                    if s == .history {
                        try? await Task.sleep(for: .seconds(0.8))
                        await scrollCanvas(by: 360, over: 1.5)
                    }
                }
            }
            try? await Task.sleep(for: .seconds(env["SEMNA_SNAPSHOT_DELAY"].flatMap(Double.init) ?? 3))
            guard let main = NSApp.windows.first(where: { $0.identifier?.rawValue.hasPrefix("main") == true && $0.isVisible }) else { exit(1) }
            // Liquid Glass in the content is only drawn into captures taken from outside the app, so a script can
            // ask for the window number and take the picture itself, then remove the file to let the app quit.
            if let handoff = env["SEMNA_SNAPSHOT_HANDOFF"] {
                // Taken while another app is in front, the window would be drawn inactive (grey controls).
                main.makeKeyAndOrderFront(nil)
                bringForward()
                try? await Task.sleep(for: .milliseconds(500))
                let r = main.frame, top = (main.screen?.frame.maxY ?? r.maxY) - r.maxY
                try? "\(main.windowNumber) \(Int(r.minX)),\(Int(top)),\(Int(r.width)),\(Int(r.height))".write(toFile: handoff, atomically: true, encoding: .utf8)
                for _ in 0..<100 where FileManager.default.fileExists(atPath: handoff) { try? await Task.sleep(for: .milliseconds(100)) }
                exit(0)
            }
            // The real window, as the window server draws it: toolbar, glass and all. A region capture also takes
            // in popovers and sheets, which are windows of their own.
            let shot = Process()
            shot.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
            if env["SEMNA_SNAPSHOT_REGION"] != nil, let screen = main.screen {
                let f = main.frame
                let top = screen.frame.maxY - f.maxY
                shot.arguments = ["-x", "-R", "\(Int(f.minX)),\(Int(top)),\(Int(f.width)),\(Int(f.height))", path]
            } else {
                shot.arguments = ["-x", "-o", "-l", "\(main.windowNumber)", path]
            }
            try? shot.run()
            shot.waitUntilExit()
            if shot.terminationStatus != 0, let view = main.contentView?.superview ?? main.contentView {
                DebugSnapshot.capture(view, to: path)
            }
            exit(0)
        }
    }

    /// A plain activate() is only a request that macOS turns down while someone works in another app.
    @MainActor static func bringForward() { NSApp.activate(ignoringOtherApps: true) }

    /// Scrolls the canvas's scroll view (the largest one in the left part of the window) step by step.
    @MainActor private static func scrollCanvas(by distance: Double, over seconds: Double) async {
        guard let window = NSApp.windows.first(where: { $0.identifier?.rawValue.hasPrefix("main") == true }),
              let root = window.contentView?.superview ?? window.contentView else { return }
        var views: [NSScrollView] = []
        func collect(_ v: NSView) {
            if let s = v as? NSScrollView { views.append(s) }
            v.subviews.forEach(collect)
        }
        collect(root)
        let canvas = views.filter { $0.convert($0.bounds, to: nil).minX < window.frame.width * 0.4 }
            .max { $0.bounds.width * $0.bounds.height < $1.bounds.width * $1.bounds.height }
        guard let scroll = canvas else { return }
        let steps = max(1, Int(seconds * 60))
        for _ in 0..<steps {
            var origin = scroll.contentView.bounds.origin
            origin.y += distance / Double(steps) * (scroll.contentView.isFlipped ? 1 : -1)
            scroll.contentView.scroll(to: scroll.contentView.constrainBoundsRect(NSRect(origin: origin, size: scroll.contentView.bounds.size)).origin)
            scroll.reflectScrolledClipView(scroll.contentView)
            try? await Task.sleep(for: .milliseconds(16))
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
