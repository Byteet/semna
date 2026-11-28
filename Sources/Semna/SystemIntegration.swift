import AppIntents
import AppKit
import CoreSpotlight
import SemnaCore
import SwiftUI

/// Requests that reach Semna from outside its window: semna:// links, the Services menu in Finder, Shortcuts and
/// Spotlight. Each one only opens a screen with files on it. Nothing here signs, and nothing here sees a PIN:
/// signing always waits for the person to review the document and enter the PIN in the app.
@MainActor
enum SystemRouter {
    /// Kept from the main window, so a request can bring the window back after it was closed.
    static var openWindow: OpenWindowAction?

    /// Called once at launch.
    static func start(_ model: AppModel) {
        NSApp.servicesProvider = FinderServices.shared
        NSUpdateDynamicServices()
        SpotlightIndex.shared.refresh(model.history)
        #if DEBUG
        if ProcessInfo.processInfo.environment["SEMNA_PRINT_SPOTLIGHT"] != nil { SpotlightIndex.shared.printIndexedAndExit() }
        // Delivers a Spotlight result the way AppKit does, through the application delegate SwiftUI installs.
        if let id = ProcessInfo.processInfo.environment["SEMNA_SPOTLIGHT_OPEN"] {
            Task { @MainActor in
                try? await Task.sleep(for: .seconds(3))
                let activity = NSUserActivity(activityType: CSSearchableItemActionType)
                activity.userInfo = [CSSearchableItemActivityIdentifier: id]
                let handled = NSApp.delegate?.application?(NSApp, continue: activity, restorationHandler: { _ in }) ?? false
                fputs("spotlight open: delegate handled=\(handled)\n", stderr)
            }
        }
        // Closes the window, leaving Semna in the menu bar, to check that a request brings it back.
        if ProcessInfo.processInfo.environment["SEMNA_CLOSE_WINDOW"] != nil {
            Task { @MainActor in
                try? await Task.sleep(for: .seconds(2))
                NSApp.windows.first { $0.identifier?.rawValue.hasPrefix("main") == true }?.close()
                fputs("window closed, visible windows=\(NSApp.windows.filter(\.isVisible).count)\n", stderr)
            }
        }
        // Runs the Shortcuts actions in-process, as the system does after launching Semna for a shortcut.
        if let path = ProcessInfo.processInfo.environment["SEMNA_RUN_INTENTS"] {
            Task { @MainActor in
                try? await Task.sleep(for: .seconds(3))
                let url = URL(fileURLWithPath: path)
                fputs("intent verify summary: \(await VerifySignaturesIntent.summary(of: url))\n", stderr)
                let verify = VerifySignaturesIntent()
                verify.file = IntentFile(fileURL: url)
                verify.showDetails = true
                _ = try? await verify.perform()
                try? await Task.sleep(for: .seconds(3))
                let history = OpenHistoryIntent()
                _ = try? await history.perform()
                try? await Task.sleep(for: .seconds(3))
                let sign = SignWithSemnaIntent()
                sign.files = [IntentFile(fileURL: url), IntentFile(data: Data("only data\n".utf8), filename: "from-shortcut.txt")]
                _ = try? await sign.perform()
            }
        }
        #endif
    }

    /// Everything macOS hands to application(_:open:). Links go to their screen, files are routed as before.
    static func open(_ urls: [URL], model: AppModel) {
        for link in urls where AppLink.isAppLink(link) {
            do {
                handle(try AppLink.parse(link))
            } catch {
                // A bad link does nothing. It may come from any app or web page, so it never gets to choose a file.
                NSSound.beep()
                #if DEBUG
                fputs("link refused: \(error)\n", stderr)
                #endif
            }
        }
        let files = urls.filter(\.isFileURL)
        if !files.isEmpty {
            model.open(files)
            #if DEBUG
            traceRoute("files \(files.map(\.lastPathComponent))")
            #endif
        }
    }

    static func handle(_ link: AppLink) {
        let model = AppModel.shared
        switch link {
        case .sign(let files):
            model.section = .sign
            model.pendingFiles = files
        case .verify(let file):
            model.verify(file)
        case .history:
            model.section = .history
        }
        showWindow()
        #if DEBUG
        traceRoute("\(link)")
        #endif
    }

    #if DEBUG
    /// Development aid: logs each request that reached a screen, and with SEMNA_ROUTE_SNAPSHOT=<folder> saves the
    /// window as it looks two seconds later, numbered in arrival order.
    private static var routed = 0
    static func traceRoute(_ what: String) {
        routed += 1
        let number = routed
        fputs("route \(number): \(what) section=\(AppModel.shared.section)\n", stderr)
        guard let folder = ProcessInfo.processInfo.environment["SEMNA_ROUTE_SNAPSHOT"] else { return }
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(2))
            guard let view = NSApp.windows.first(where: { $0.identifier?.rawValue.hasPrefix("main") == true })?.contentView else { return }
            DebugSnapshot.capture(view, to: "\(folder)/route-\(number).png")
        }
    }
    #endif

    /// Opens one record in History, for a Spotlight result.
    static func showHistory(entry: UUID) {
        HistoryFocus.shared.entry = entry
        AppModel.shared.section = .history
        showWindow()
        #if DEBUG
        traceRoute("history entry \(entry)")
        #endif
    }

    static func showWindow() {
        NSApp.activate()
        if let window = NSApp.windows.first(where: { $0.identifier?.rawValue.hasPrefix("main") == true }) {
            window.makeKeyAndOrderFront(nil)
        } else {
            openWindow?(id: "main")
        }
    }
}

extension View {
    /// Lets requests from other apps reopen the main window.
    func keepsWindowOpener() -> some View { modifier(WindowOpenerKeeper()) }
}

private struct WindowOpenerKeeper: ViewModifier {
    @Environment(\.openWindow) private var openWindow
    func body(content: Content) -> some View {
        content
            .onAppear { SystemRouter.openWindow = openWindow }
            // Belt and braces: SwiftUI may deliver a Spotlight result to the window instead of the app delegate.
            .onContinueUserActivity(CSSearchableItemActionType) { SpotlightIndex.open($0) }
    }
}

/// The record History should select when it next shows, set by a Spotlight result.
@Observable
final class HistoryFocus {
    static let shared = HistoryFocus()
    var entry: UUID?
}

/// "Sign with Semna" and "Verify with Semna" in Finder's Quick Actions and Services menus. Declared under NSServices
/// in Info.plist.
final class FinderServices: NSObject {
    static let shared = FinderServices()

    @objc func signFiles(_ pasteboard: NSPasteboard, userData: String?, error: AutoreleasingUnsafeMutablePointer<NSString>) {
        let files = Self.files(on: pasteboard)
        guard !files.isEmpty else { return }
        MainActor.assumeIsolated { SystemRouter.handle(.sign(files)) }
    }

    @objc func verifyFiles(_ pasteboard: NSPasteboard, userData: String?, error: AutoreleasingUnsafeMutablePointer<NSString>) {
        // The Verify screen checks one file at a time.
        guard let file = Self.files(on: pasteboard).first else { return }
        MainActor.assumeIsolated { SystemRouter.handle(.verify(file)) }
    }

    /// Regular files only. Folders and packages could reach here through a custom selection.
    private static func files(on pasteboard: NSPasteboard) -> [URL] {
        let urls = pasteboard.readObjects(forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true]) as? [URL] ?? []
        return urls.filter { (try? $0.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile) == true }
    }
}

extension AppDelegate {
    /// A Spotlight result for a signed document.
    func application(_ application: NSApplication, continue userActivity: NSUserActivity, restorationHandler: @escaping ([any NSUserActivityRestoring]) -> Void) -> Bool {
        MainActor.assumeIsolated { SpotlightIndex.open(userActivity) }
    }
}
