// SemnaLauncher: a login item that opens Semna when a signature token or a smart card reader is plugged in.
//
// It lives inside Semna.app at Contents/Library/LoginItems/SemnaLauncher.app and runs only while the user has
// "Open Semna when a token or card reader is plugged in" turned on: Semna registers it with
// SMAppService.loginItem(identifier:) when the setting goes on and unregisters it (which also stops it) when it goes
// off. It checks the setting itself as well, and quits if it finds it off.
//
// While waiting it does nothing at all: IOKit delivers USB arrivals as Mach messages to the run loop, so the process
// sleeps in the kernel until a matching device appears. No timers, no polling, no network, no files.
import AppKit
import IOKit
import IOKit.usb

let mainBundleID = "app.semna.mac"
let settingKey = "openOnTokenInsert"

/// USB vendors of the tokens STISC issues: Aladdin/SafeNet (eToken), bit4id, Feitian (ePass2003), ACS (CryptoMate).
let tokenVendors: [Int] = [0x0529, 0x25DD, 0x096E, 0x072F]
/// USB interface class of smart card readers (CCID), whoever makes them.
let ccidInterfaceClass = 0x0B

/// One device often matches more than once (the device and its interfaces), and a wake from sleep re-announces
/// everything already plugged in. Both are ignored.
let quietAfterLaunch: TimeInterval = 5
let quietAfterWake: TimeInterval = 15

var lastLaunch = Date.distantPast
var ignoreUntil = Date.distantPast

func settingIsOn() -> Bool {
    // Semna is not sandboxed, so its preferences can be read by bundle identifier.
    UserDefaults(suiteName: mainBundleID)?.object(forKey: settingKey) as? Bool ?? false
}

/// Semna.app, which contains this helper. Found by bundle identifier if the helper was copied somewhere else.
func mainAppURL() -> URL? {
    let enclosing = Bundle.main.bundleURL
        .deletingLastPathComponent()   // LoginItems
        .deletingLastPathComponent()   // Library
        .deletingLastPathComponent()   // Contents
        .deletingLastPathComponent()   // Semna.app
    if Bundle(url: enclosing)?.bundleIdentifier == mainBundleID { return enclosing }
    return NSWorkspace.shared.urlForApplication(withBundleIdentifier: mainBundleID)
}

func openSemna() {
    let now = Date()
    guard now >= ignoreUntil, now.timeIntervalSince(lastLaunch) >= quietAfterLaunch else { return }
    guard settingIsOn() else { exit(0) }
    guard let app = mainAppURL() else { return }
    lastLaunch = now
    let configuration = NSWorkspace.OpenConfiguration()
    configuration.activates = true
    // Launches Semna, or brings the running one forward, which reopens its window.
    NSWorkspace.shared.openApplication(at: app, configuration: configuration) { _, _ in }
}

/// Empties an iterator. IOKit only sends further notifications once the iterator has been read to the end.
func drain(_ iterator: io_iterator_t) -> Bool {
    var found = false
    while case let service = IOIteratorNext(iterator), service != 0 {
        found = true
        IOObjectRelease(service)
    }
    return found
}

let onMatch: IOServiceMatchingCallback = { _, iterator in
    if drain(iterator) { openSemna() }
}

guard settingIsOn() else { exit(0) }

guard let port = IONotificationPortCreate(kIOMainPortDefault) else { exit(1) }
CFRunLoopAddSource(CFRunLoopGetMain(), IONotificationPortGetRunLoopSource(port).takeUnretainedValue(), .defaultMode)

var iterators: [io_iterator_t] = []
func watch(_ matching: NSMutableDictionary) {
    var iterator: io_iterator_t = 0
    guard IOServiceAddMatchingNotification(port, kIOFirstMatchNotification, matching as CFDictionary, onMatch, nil, &iterator) == KERN_SUCCESS else { return }
    // Devices already plugged in when the helper starts (at login, or when the setting is turned on) do not count.
    _ = drain(iterator)
    iterators.append(iterator)
}

for vendor in tokenVendors {
    let matching = IOServiceMatching(kIOUSBHostDeviceClassName) as NSMutableDictionary
    matching[kUSBVendorID] = vendor
    watch(matching)
}
let readers = IOServiceMatching(kIOUSBHostInterfaceClassName) as NSMutableDictionary
readers[kUSBInterfaceClass] = ccidInterfaceClass
watch(readers)

NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.didWakeNotification, object: nil, queue: nil) { _ in
    ignoreUntil = Date().addingTimeInterval(quietAfterWake)
}

CFRunLoopRun()
