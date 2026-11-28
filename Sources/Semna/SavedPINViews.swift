import SemnaCore
import SwiftUI

/// The rules for a saved PIN, shared by the PIN sheet and the website approval window.
enum SavedPIN {
    static var store: SavedPINStore { .shared }

    static func key(_ token: TokenSnapshot, _ certificate: TokenCertificate) -> SavedPINKey {
        SavedPINKey(serial: token.serial, certificate: certificate.certificate)
    }

    static func isSaved(_ token: TokenSnapshot, _ certificate: TokenCertificate) -> Bool {
        // A token that reports no serial cannot be told apart from another, so nothing is saved or offered for it.
        !token.serial.isEmpty && store.contains(key(token, certificate))
    }

    static func canRemember(_ token: TokenSnapshot) -> Bool { !token.serial.isEmpty }

    /// Errors that mean the token refused this PIN. A saved PIN that gets one is deleted at once and never tried
    /// again, because tokens lock after a few wrong attempts.
    static func refusesPIN(_ error: Error) -> Bool {
        switch error as? SemnaError {
        case .wrongPIN, .pinLocked, .pinLength, .pinRejected: true
        default: false
        }
    }

    /// Touch ID or the login password, then the PIN. nil when the person cancelled or nothing is saved.
    static func load(_ token: TokenSnapshot, _ certificate: TokenCertificate) async -> Data? {
        let key = key(token, certificate), reason = tr("pin.touchReason")
        return try? await Task.detached(priority: .userInitiated) { try await store.load(key, reason: reason) }.value
    }

    /// Saves a PIN the token has just accepted. Returns false when the keychain refused it.
    static func save(_ pin: Data, token: TokenSnapshot, certificate: TokenCertificate) -> Bool {
        guard canRemember(token) else { return false }
        do {
            try SavedPINStore.shared.save(pin, for: key(token, certificate), name: certificate.certificate.displayName, tokenLabel: token.label)
            return true
        } catch {
            return false
        }
    }
}

/// "Remember PIN for this token", with what that means right under it.
struct RememberPINToggle: View {
    @Binding var isOn: Bool
    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Toggle(tr("pin.remember"), isOn: $isOn).toggleStyle(.checkbox)
            Text(isOn ? tr("pin.remember.hint") : tr("pin.notStored"))
                .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                .padding(.leading, 20)
        }
    }
}

/// The button that signs with the saved PIN.
struct SavedPINButton: View {
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Label(tr("pin.useSaved"), systemImage: "touchid")
        }
    }
}

/// Settings: every saved PIN, and a way to delete each or all of them.
struct SavedPINSettings: View {
    @State private var entries: [SavedPINEntry] = []
    @State private var confirmingAll = false

    var body: some View {
        Form {
            Section(tr("savedPins.title")) {
                Text(tr("savedPins.explain")).font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                if entries.isEmpty {
                    Text(tr("savedPins.empty")).foregroundStyle(.secondary)
                }
                ForEach(entries) { entry in
                    HStack(spacing: 10) {
                        Image(systemName: "key.fill").foregroundStyle(Color.ink)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(entry.name.isEmpty ? tr("savedPins.serial", entry.key.serial) : entry.name)
                            Text([entry.tokenLabel.isEmpty ? nil : entry.tokenLabel,
                                  tr("savedPins.serial", entry.key.serial),
                                  entry.created.map { tr("savedPins.saved", Formatters.date($0)) }]
                                .compactMap { $0 }.joined(separator: ", "))
                                .font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Button(tr("savedPins.delete"), role: .destructive) {
                            SavedPIN.store.delete(entry.key)
                            reload()
                        }
                    }
                }
            }
            if !entries.isEmpty {
                HStack {
                    Spacer()
                    Button(tr("savedPins.deleteAll"), role: .destructive) { confirmingAll = true }
                }
            }
        }
        .formStyle(.grouped)
        .frame(height: 360)
        .onAppear(perform: reload)
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in reload() }
        .confirmationDialog(tr("savedPins.deleteAll"), isPresented: $confirmingAll, titleVisibility: .visible) {
            Button(tr("savedPins.deleteAll"), role: .destructive) {
                SavedPIN.store.deleteAll()
                reload()
            }
            Button(tr("common.cancel"), role: .cancel) {}
        }
    }

    private func reload() { entries = SavedPIN.store.list() }
}
