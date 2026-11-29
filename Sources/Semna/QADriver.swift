#if DEBUG
import AppKit
import SemnaCore
import SwiftUI

/// Development aid, compiled out of release builds: lets a QA runner drive the running app the way a person would,
/// also on a Mac whose screen is locked, where real input cannot reach it.
///
/// With SEMNA_QA_INBOX=<folder>, every `*.cmd` file dropped there is run line by line, and its output is written
/// beside it as `*.out` (the `.cmd` file is removed first, so a runner waits for the `.out`). Clicks are mouse events
/// posted to the app's event queue, hit-tested like real ones, and shortcuts and typing are posted key events, so every
/// action goes through the same code a person's input does. Files arrive the ways macOS delivers them (open, Finder
/// Services, semna:// links, a drop). The runner finds controls from outside, through the accessibility API. Only the
/// open and save panels are answered by the script (`panel`), because they belong to another process.
@MainActor
enum QADriver {
    /// Answers for the next open or save panels, in order. An empty list stands for Cancel.
    static var panelAnswers: [[URL]] = []
    private static var inbox: URL?
    private static var started = false
    private static var stall = MainThreadWatch()

    static func start() {
        guard !started, let path = ProcessInfo.processInfo.environment["SEMNA_QA_INBOX"] else { return }
        started = true
        let url = URL(fileURLWithPath: path, isDirectory: true)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        inbox = url
        stall.start()
        Task { @MainActor in
            while true {
                await poll()
                try? await Task.sleep(for: .milliseconds(25))
            }
        }
        fputs("qa: driver listening in \(path)\n", stderr)
    }

    /// The answer a panel gets instead of showing, when the script queued one.
    static func takePanelAnswer() -> [URL]? {
        guard !panelAnswers.isEmpty else { return nil }
        return panelAnswers.removeFirst()
    }

    private static func poll() async {
        guard let inbox, let files = try? FileManager.default.contentsOfDirectory(at: inbox, includingPropertiesForKeys: nil) else { return }
        for file in files.filter({ $0.pathExtension == "cmd" }).sorted(by: { $0.lastPathComponent < $1.lastPathComponent }) {
            guard let text = try? String(contentsOf: file, encoding: .utf8) else { continue }
            try? FileManager.default.removeItem(at: file)
            var out: [String] = []
            for line in text.split(separator: "\n").map({ $0.trimmingCharacters(in: .whitespaces) }) where !line.isEmpty && !line.hasPrefix("#") {
                do {
                    let result = try await run(line)
                    out.append(result.isEmpty ? "ok \(line)" : result)
                } catch {
                    out.append("ERROR \(line): \(error)")
                    break
                }
            }
            try? out.joined(separator: "\n").write(to: file.deletingPathExtension().appendingPathExtension("out"), atomically: true, encoding: .utf8)
        }
    }

    struct Failure: Error, CustomStringConvertible { let description: String }

    // MARK: Commands

    private static func run(_ line: String) async throws -> String {
        let words = split(line)
        guard let command = words.first else { return "" }
        let a = Array(words.dropFirst())
        let model = AppModel.shared
        switch command {
        case "clickat":
            // Window coordinates from the top left, like a screenshot of the window.
            guard let w = mainWindow else { throw Failure(description: "no window") }
            let p = CGPoint(x: Double(a[0]) ?? 0, y: w.frame.height - (Double(a[1]) ?? 0))
            try click(screen: w.convertPoint(toScreen: p), count: 1)
            return ""
        case "key":
            try key(a[0])
            return ""
        case "type":
            for ch in a.joined(separator: " ") { try key(String(ch), literal: true) }
            return ""
        case "menu":
            // menu <top title> <item title>: performs the menu item, as choosing it with the mouse does.
            guard let top = NSApp.mainMenu?.items.first(where: { $0.title == a[0] })?.submenu else { throw Failure(description: "no menu \(a[0])") }
            top.update()
            guard let i = top.items.firstIndex(where: { $0.title == a[1] || $0.title.hasPrefix(a[1]) }) else { throw Failure(description: "no item \(a[1]) in \(top.items.map(\.title))") }
            guard top.items[i].isEnabled else { throw Failure(description: "disabled \(a[1])") }
            top.performActionForItem(at: i)
            return "menu \(top.items[i].title)"
        case "menus":
            return (NSApp.mainMenu?.items ?? []).map { item in
                item.submenu?.update()
                return item.title + ": " + (item.submenu?.items.map { $0.isSeparatorItem ? "-" : $0.title + ($0.isEnabled ? "" : "(off)") + ($0.keyEquivalent.isEmpty ? "" : "[⌘\($0.keyEquivalent)]") }.joined(separator: " | ") ?? "")
            }.joined(separator: "\n")
        case "panel":
            // panel <path>[:<path>…] | panel cancel : the answer for the next open or save panel.
            panelAnswers.append(a.first == "cancel" ? [] : a.joined(separator: " ").split(separator: ":").map { URL(fileURLWithPath: String($0)) })
            return "queued panel answer (\(panelAnswers.count) waiting)"
        case "open":
            // As Finder or the Dock hands files to the app.
            NSApp.delegate?.application?(NSApp, open: a.joined(separator: " ").split(separator: ":").map { URL(fileURLWithPath: String($0)) })
            return ""
        case "link":
            NSApp.delegate?.application?(NSApp, open: [URL(string: a[0])!])
            return ""
        case "service":
            // service sign|verify <paths>: the Finder Services entry, with the files on a pasteboard as Finder puts them.
            let pb = NSPasteboard(name: NSPasteboard.Name("semna.qa.\(UUID().uuidString)"))
            pb.clearContents()
            pb.writeObjects(a.dropFirst().joined(separator: " ").split(separator: ":").map { URL(fileURLWithPath: String($0)) as NSURL })
            var err: NSString = ""
            if a[0] == "sign" { FinderServices.shared.signFiles(pb, userData: nil, error: &err) } else { FinderServices.shared.verifyFiles(pb, userData: nil, error: &err) }
            return ""
        case "dropat":
            guard let w = mainWindow else { throw Failure(description: "no window") }
            let p = w.convertPoint(toScreen: CGPoint(x: Double(a[0]) ?? 0, y: w.frame.height - (Double(a[1]) ?? 0)))
            let urls = a.dropFirst(2).joined(separator: " ").split(separator: ":").map { URL(fileURLWithPath: String($0)) }
            return try drop(urls, on: CGRect(origin: p, size: .zero))
        case "site":
            // site <METHOD> <path> <origin> [body file]: a website's request, handed to the running bridge exactly as the
            // local server hands it over (Host as a browser sends it to the plain port).
            guard let bridge = BrowserLinkController.shared.debugBridge else { throw Failure(description: "link is off") }
            var headers = ["host": "127.0.0.1:\(BrowserLinkController.plainPort)", "origin": a[2], "accept": "application/json"]
            var body = Data()
            if a.count > 3, a[3] != "&" { body = try Data(contentsOf: URL(fileURLWithPath: a[3])); headers["content-type"] = "application/json" }
            let path = a[1]
            let started = Date()
            let request = LinkRequest(method: a[0], path: path, headers: headers, body: body)
            let describe: (LinkResponse) -> String = { r in
                let text = String(data: r.body.prefix(300), encoding: .utf8) ?? "\(r.body.count) bytes"
                return "\(r.status) in \(Int(Date().timeIntervalSince(started) * 1000)) ms location=\(r.headers["Location"] ?? "-") error=\(r.headers["error"] ?? "-") body=\(text)"
            }
            // A request that waits for the approval window runs on its own, so the driver can act on that window.
            if a.last == "&" {
                Task { @MainActor in fputs("qa: site \(a[0]) \(path) -> \(describe(await bridge.handle(request)))\n", stderr) }
                return "started \(a[0]) \(path)"
            }
            return describe(await bridge.handle(request))
        case "droptargets":
            var out: [String] = []
            func visit(_ v: NSView, _ d: Int) {
                if !v.registeredDraggedTypes.isEmpty { out.append("\(String(repeating: " ", count: d))\(type(of: v)) \(v.registeredDraggedTypes.count) types \(v.frame)") }
                v.subviews.forEach { visit($0, d + 1) }
            }
            if let w = mainWindow, let root = w.contentView?.superview { visit(root, 0) }
            return out.joined(separator: "\n")
        case "wait":
            try await Task.sleep(for: .milliseconds(Int(a[0]) ?? 100))
            return ""
        case "activate":
            NSApp.activate(ignoringOtherApps: true)
            mainWindow?.makeKeyAndOrderFront(nil)
            mainWindow?.makeKey()
            return "key window: \(NSApp.keyWindow?.title ?? "none")"
        case "state":
            return state()
        case "section":
            if let s = AppSection(rawValue: a[0]) { model.section = s }
            return ""
        case "lang":
            model.language = a[0]
            return ""
        case "appearance":
            NSApp.appearance = a[0] == "auto" ? nil : NSAppearance(named: a[0] == "dark" ? .darkAqua : .aqua)
            return ""
        case "resize":
            guard let w = mainWindow else { throw Failure(description: "no window") }
            var f = w.frame
            let size = CGSize(width: Double(a[0]) ?? f.width, height: Double(a[1]) ?? f.height)
            f.origin.y += f.height - size.height
            f.size = size
            w.setFrame(f, display: true, animate: a.contains("animate"))
            return "window \(Int(w.frame.width))x\(Int(w.frame.height))"
        case "tokencheck":
            // "mock" only when every token is the mock module's and the PIN request is for its test certificate, so a
            // runner never types a test PIN into a real token.
            let m = AppModel.shared
            let mock = !m.tokens.isEmpty && m.tokens.allSatisfy { $0.driver.hasSuffix("libMockToken.dylib") }
                && (m.pinRequest.map { $0.token.driver.hasSuffix("libMockToken.dylib") } ?? true)
            return mock ? "mock" : "REAL TOKEN PRESENT: \(m.tokens.map(\.driver))"
        case "screens":
            return NSScreen.screens.map { "frame \($0.frame) visible \($0.visibleFrame)" }.joined(separator: "\n") + "\nmouse \(NSEvent.mouseLocation) main \(NSScreen.main?.frame ?? .zero)"
        case "panels":
            return NSApp.windows.filter { $0 is NSPanel && $0.isVisible }.map { "\(type(of: $0)) '\($0.title)' \(Int($0.frame.width))x\(Int($0.frame.height))" }.joined(separator: "\n")
        case "cancelpanels":
            // Cancels open or save panels that a run left open (they run modally).
            var n = 0
            for w in NSApp.windows where w.isVisible { if let p = w as? NSSavePanel { p.cancel(nil); n += 1 } }
            return "cancelled \(n)"
        case "closewin":
            NSApp.windows.first { $0.isVisible && $0.title == a.joined(separator: " ") }?.performClose(nil)
            return ""
        case "closepanel":
            // Closes the frontmost website panel with its close button, as a person would.
            NSApp.windows.last { $0 is NSPanel && $0.isVisible && $0.styleMask.contains(.titled) }?.performClose(nil)
            return ""
        case "close":
            mainWindow?.performClose(nil)
            return ""
        case "reopen":
            SystemRouter.showWindow()
            return ""
        case "snapshot":
            guard let w = mainWindow ?? NSApp.windows.first(where: \.isVisible), let v = w.contentView?.superview ?? w.contentView else { throw Failure(description: "no window") }
            DebugSnapshot.capture(v, to: a[0])
            return "snapshot \(a[0])"
        case "snapwin":
            // Any window by title substring, sheets and panels included.
            guard let w = NSApp.windows.first(where: { $0.isVisible && ($0.title.contains(a[0]) || String(describing: type(of: $0)).contains(a[0])) }), let v = w.contentView?.superview ?? w.contentView else { throw Failure(description: "no window \(a[0])") }
            DebugSnapshot.capture(v, to: a[1])
            return "snapshot \(a[1])"
        case "windows":
            return NSApp.windows.map { "\(type(of: $0)) '\($0.title)' visible=\($0.isVisible) key=\($0.isKeyWindow) sheet=\($0.isSheet) attached=\($0.attachedSheet != nil) \(Int($0.frame.width))x\(Int($0.frame.height))" }.joined(separator: "\n")
        case "stall":
            let s = stall.report(reset: a.first == "reset")
            return s
        case "storm":
            // storm <count> <click|key|menu|mix> <delay ms> <x,y of the four mode buttons in window coordinates>
            let points = a.dropFirst(3).map { $0.split(separator: ",").compactMap { Double($0) } }.filter { $0.count == 2 }.map { CGPoint(x: $0[0], y: $0[1]) }
            return try await storm(count: Int(a[0]) ?? 100, how: a.count > 1 ? a[1] : "mix", delay: Int(a.count > 2 ? a[2] : "30") ?? 30, points: points)
        case "eval":
            return evaluate(a[0])
        case "quit":
            NSApp.terminate(nil)
            return ""
        default:
            throw Failure(description: "unknown command \(command)")
        }
    }

    private static func split(_ line: String) -> [String] {
        // Words, with "double quotes" keeping spaces.
        var out: [String] = [], current = "", quoted = false
        for ch in line {
            if ch == "\"" { quoted.toggle(); continue }
            if ch == " " && !quoted { if !current.isEmpty { out.append(current); current = "" }; continue }
            current.append(ch)
        }
        if !current.isEmpty { out.append(current) }
        return out
    }

    /// A few model facts, for asserting what the screen should show.
    private static func evaluate(_ what: String) -> String {
        let m = AppModel.shared
        switch what {
        case "section": return m.section.rawValue
        case "pending": return m.pendingFiles.map(\.lastPathComponent).joined(separator: ",")
        case "pin": return m.pinRequest == nil ? "none" : "open"
        case "drawer": return m.tokenPanelOpen ? "open" : "closed"
        case "tokens": return "\(m.tokens.count)"
        case "step": return m.signStep?.rawValue ?? "none"
        case "history": return "\(m.history.records.count)"
        case "link": return "\(BrowserLinkController.shared.status)"
        case "stamp": return "page \(m.signSession.stampPage) rect \(m.signSession.stampRect) visible \(m.signSession.visible)"
        default: return "?"
        }
    }

    private static func state() -> String {
        let m = AppModel.shared
        return "section=\(m.section.rawValue) drawer=\(m.tokenPanelOpen) pin=\(m.pinRequest != nil) tokenSheet=\(m.tokenSheet != nil) step=\(m.signStep?.rawValue ?? "-") pending=\(m.pendingFiles.count) tokens=\(m.tokens.count) windows=\(NSApp.windows.filter(\.isVisible).count) sheets=\(NSApp.windows.filter { $0.isVisible && $0.isSheet }.count)"
    }

    // MARK: Rapid mode switching

    /// Switches between the four modes as fast as a person hammering the bar would: pressing the bar's buttons,
    /// clicking them, and Command-1 to 4. Checks at the end that the selected mode is the last one asked for.
    private static func storm(count: Int, how: String, delay: Int, points: [CGPoint]) async throws -> String {
        var last = AppModel.shared.section
        let started = Date()
        for i in 0..<count {
            var target = AppSection.modes.randomElement()!
            if target == last { target = AppSection.modes[(AppSection.modes.firstIndex(of: target)! + 1) % 4] }
            last = target
            let index = AppSection.modes.firstIndex(of: target)!
            let way = how == "mix" ? ["click", "key", "menu"][i % 3] : how
            switch way {
            case "click":
                guard points.count == 4, let w = mainWindow else { throw Failure(description: "click storm needs the four button points") }
                try click(screen: w.convertPoint(toScreen: CGPoint(x: points[index].x, y: w.frame.height - points[index].y)), count: 1)
            case "key": try key("cmd+\(index + 1)")
            case "menu":
                if let view = NSApp.mainMenu?.items.first(where: { $0.submenu?.items.contains { $0.keyEquivalent == "1" && $0.keyEquivalentModifierMask == .command } == true })?.submenu,
                   let item = view.items.firstIndex(where: { $0.keyEquivalent == "\(index + 1)" && $0.keyEquivalentModifierMask == .command }) {
                    view.performActionForItem(at: item)
                }
            default: throw Failure(description: "bad way \(way)")
            }
            if delay > 0 { try await Task.sleep(for: .milliseconds(delay)) } else { await Task.yield() }
        }
        try await Task.sleep(for: .milliseconds(700))
        let ok = AppModel.shared.section == last
        return "storm \(count) via \(how) delay \(delay)ms in \(Int(Date().timeIntervalSince(started) * 1000)) ms: asked \(last.rawValue), model \(AppModel.shared.section.rawValue) \(ok ? "OK" : "MISMATCH")"
    }

    private static var mainWindow: NSWindow? { NSApp.windows.first { $0.identifier?.rawValue.hasPrefix("main") == true && $0.isVisible } }

    private static func roots() -> [NSWindow] {
        let visible = NSApp.windows.filter { $0.isVisible && $0.className != "NSStatusBarWindow" }
        return visible.filter(\.isSheet).reversed() + visible.filter { !$0.isSheet }
    }

    // MARK: Events

    private static var eventNumber = 1000

    /// A click at a point on the screen, posted to the app's event queue as a mouse down and up, so it is hit-tested
    /// and handled exactly like a real click.
    private static func click(screen point: CGPoint, count: Int) throws {
        guard let w = NSApp.windows.reversed().first(where: { $0.isVisible && $0.frame.contains(point) && !$0.className.contains("StatusBar") }) else {
            throw Failure(description: "no window under \(point)")
        }
        let p = w.convertPoint(fromScreen: point)
        for n in 1...count {
            for type in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
                eventNumber += 1
                guard let e = NSEvent.mouseEvent(with: type, location: p, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: w.windowNumber,
                                                 context: nil, eventNumber: eventNumber, clickCount: n, pressure: type == .leftMouseDown ? 1 : 0) else { continue }
                NSApp.postEvent(e, atStart: false)
            }
        }
    }

    private static let codes: [String: UInt16] = ["a": 0, "s": 1, "d": 2, "f": 3, "h": 4, "g": 5, "z": 6, "x": 7, "c": 8, "v": 9, "b": 11, "q": 12, "w": 13, "e": 14, "r": 15, "y": 16, "t": 17, "1": 18, "2": 19, "3": 20, "4": 21, "6": 22, "5": 23, "=": 24, "9": 25, "7": 26, "-": 27, "8": 28, "0": 29, "o": 31, "u": 32, "i": 34, "p": 35, "return": 36, "l": 37, "j": 38, "k": 40, ",": 43, "n": 45, "m": 46, ".": 47, "tab": 48, "space": 49, "delete": 51, "esc": 53, "left": 123, "right": 124, "down": 125, "up": 126]

    /// A key, with modifiers as in "cmd+shift+t", posted to the app's queue for its key window.
    private static func key(_ spec: String, literal: Bool = false) throws {
        var parts = literal ? [spec] : spec.split(separator: "+").map(String.init)
        let k = parts.removeLast()
        var flags: NSEvent.ModifierFlags = []
        for m in parts {
            switch m.lowercased() {
            case "cmd": flags.insert(.command)
            case "shift": flags.insert(.shift)
            case "alt", "opt": flags.insert(.option)
            case "ctrl": flags.insert(.control)
            default: throw Failure(description: "unknown modifier \(m)")
            }
        }
        let special: [String: String] = ["return": "\r", "tab": "\t", "esc": "\u{1b}", "space": " ", "delete": "\u{7f}",
                                         "left": String(UnicodeScalar(NSLeftArrowFunctionKey)!), "right": String(UnicodeScalar(NSRightArrowFunctionKey)!),
                                         "up": String(UnicodeScalar(NSUpArrowFunctionKey)!), "down": String(UnicodeScalar(NSDownArrowFunctionKey)!)]
        let chars = literal ? k : (special[k.lowercased()] ?? k.lowercased())
        let code = codes[literal ? k.lowercased() : k.lowercased()] ?? 0
        let window = NSApp.keyWindow ?? roots().first
        for type in [NSEvent.EventType.keyDown, .keyUp] {
            guard let e = NSEvent.keyEvent(with: type, location: .zero, modifierFlags: flags, timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: window?.windowNumber ?? 0,
                                           context: nil, characters: chars, charactersIgnoringModifiers: chars, isARepeat: false, keyCode: code) else { continue }
            NSApp.postEvent(e, atStart: false)
        }
    }

    /// Drags files from another app onto a point and drops them, through the destination view's NSDraggingDestination
    /// methods, as AppKit calls them during a real drag.
    private static func drop(_ urls: [URL], on rect: CGRect) throws -> String {
        let point = CGPoint(x: rect.midX, y: rect.midY)
        guard let w = NSApp.windows.reversed().first(where: { $0.isVisible && $0.frame.contains(point) }), let content = w.contentView?.superview ?? w.contentView else {
            throw Failure(description: "no window under \(point)")
        }
        let p = w.convertPoint(fromScreen: point)
        // SwiftUI puts its drop destinations in views of their own beside the content, so the target is the smallest
        // view registered for dragged types that lies under the point, as AppKit picks it during a drag.
        var targets: [NSView] = []
        func visit(_ v: NSView) {
            if !v.isHiddenOrHasHiddenAncestor, !v.registeredDraggedTypes.isEmpty, v.convert(v.bounds, to: nil).contains(p) { targets.append(v) }
            v.subviews.forEach(visit)
        }
        visit(content)
        guard let target = targets.min(by: { $0.bounds.width * $0.bounds.height < $1.bounds.width * $1.bounds.height }) else {
            throw Failure(description: "no drop target under \(p)")
        }
        let pb = NSPasteboard(name: NSPasteboard.Name("semna.qa.drag.\(UUID().uuidString)"))
        pb.clearContents()
        pb.writeObjects(urls as [NSURL])
        let info = FakeDrag(window: w, location: p, pasteboard: pb)
        let entered = target.draggingEntered(info)
        _ = target.draggingUpdated(info)
        guard !entered.isEmpty else {
            target.draggingExited(info)
            return "drop refused by \(type(of: target))"
        }
        let accepted = target.prepareForDragOperation(info)
        let performed = accepted && target.performDragOperation(info)
        target.concludeDragOperation(info)
        return "drop on \(type(of: target)): entered=\(entered.rawValue) performed=\(performed)"
    }
}

private final class FakeDrag: NSObject, NSDraggingInfo {
    let window: NSWindow
    let location: NSPoint
    let pasteboard: NSPasteboard
    init(window: NSWindow, location: NSPoint, pasteboard: NSPasteboard) { self.window = window; self.location = location; self.pasteboard = pasteboard }
    var draggingDestinationWindow: NSWindow? { window }
    var draggingSourceOperationMask: NSDragOperation { [.copy, .generic, .link] }
    var draggingLocation: NSPoint { location }
    var draggedImageLocation: NSPoint { location }
    var draggedImage: NSImage? { nil }
    var draggingPasteboard: NSPasteboard { pasteboard }
    var draggingSource: Any? { nil }
    var draggingSequenceNumber: Int { 4242 }
    func slideDraggedImage(to screenPoint: NSPoint) {}
    var draggingFormation: NSDraggingFormation = .default
    var animatesToDestination = false
    var numberOfValidItemsForDrop = 1
    func enumerateDraggingItems(options enumOpts: NSDraggingItemEnumerationOptions = [], for view: NSView?, classes classArray: [AnyClass], searchOptions: [NSPasteboard.ReadingOptionKey: Any] = [:], using block: (NSDraggingItem, Int, UnsafeMutablePointer<ObjCBool>) -> Void) {
        let objects = pasteboard.readObjects(forClasses: classArray, options: searchOptions) ?? []
        var stop: ObjCBool = false
        for (i, o) in objects.enumerated() {
            guard let writer = o as? NSPasteboardWriting else { continue }
            block(NSDraggingItem(pasteboardWriter: writer), i, &stop)
            if stop.boolValue { break }
        }
    }
    var springLoadingHighlight: NSSpringLoadingHighlight { .none }
    func resetSpringLoading() {}
}

/// Measures how long the main thread goes without answering, from a background thread, so a hang shows up in
/// the QA output even when nothing is drawn on screen.
private final class MainThreadWatch: @unchecked Sendable {
    private let lock = NSLock()
    private var worst: Double = 0
    private var over250 = 0
    private var samples = 0

    func start() {
        Thread.detachNewThread { [self] in
            while true {
                let sent = Date()
                let done = DispatchSemaphore(value: 0)
                DispatchQueue.main.async { done.signal() }
                done.wait()
                let ms = Date().timeIntervalSince(sent) * 1000
                lock.lock()
                samples += 1
                worst = max(worst, ms)
                if ms > 250 { over250 += 1 }
                lock.unlock()
                if ms > 2000 { fputs("qa: main thread blocked for \(Int(ms)) ms\n", stderr) }
                Thread.sleep(forTimeInterval: 0.05)
            }
        }
    }

    func report(reset: Bool) -> String {
        lock.lock(); defer { lock.unlock() }
        let s = "main thread: worst \(Int(worst)) ms, \(over250) stalls over 250 ms in \(samples) samples"
        if reset { worst = 0; over250 = 0; samples = 0 }
        return s
    }
}

#endif
