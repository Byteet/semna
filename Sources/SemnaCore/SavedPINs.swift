import Foundation
import LocalAuthentication
import Security

/// Identifies one saved PIN: the token's serial number plus the SHA-256 of the certificate it signs with, so a
/// PIN saved for one token is never offered for another, even one holding a renewed certificate.
public struct SavedPINKey: Hashable, Sendable {
    public let serial: String
    /// Lowercase hex.
    public let certificateSHA256: String
    public init(serial: String, certificateSHA256: String) {
        self.serial = serial; self.certificateSHA256 = certificateSHA256.lowercased()
    }
    public init(serial: String, certificate: Certificate) {
        self.init(serial: serial, certificateSHA256: certificate.sha256.hex)
    }
    /// The keychain account name. Serials are printable ASCII on every token seen so far.
    var account: String { "\(serial)|\(certificateSHA256)" }
    init?(account: String) {
        guard let bar = account.lastIndex(of: "|") else { return nil }
        self.init(serial: String(account[..<bar]), certificateSHA256: String(account[account.index(after: bar)...]))
    }
}

/// What Settings lists. Read from the item's attributes only, which never needs Touch ID.
public struct SavedPINEntry: Identifiable, Hashable, Sendable {
    public let key: SavedPINKey
    /// The certificate holder's name, as shown in Semna.
    public let name: String
    public let tokenLabel: String
    public let created: Date?
    public var id: String { key.account }
}

/// PINs the user chose to remember, kept in this Mac's keychain and read only after Touch ID or the login password.
/// Nothing here ever leaves the Mac or goes into a log.
///
/// Where they live, and why:
/// - First choice is the data-protection keychain, with an access control of `.userPresence`, so the keychain
///   itself refuses to hand out the PIN until Touch ID or the login password succeeds.
/// - That keychain needs the `keychain-access-groups` (or `application-identifier`) entitlement, and for an app
///   outside the Mac App Store those are restricted entitlements that only a provisioning profile can grant.
///   Semna is distributed with a Developer ID and no provisioning profile, so in practice `SecItemAdd` answers
///   `errSecMissingEntitlement` (-34018) there.
/// - The fallback is the login keychain (the file-based one). An item Semna creates there trusts only Semna's code
///   signature: any other app asking for it gets a macOS prompt for the keychain password, and is refused unless
///   the user agrees. Because that keychain has no per-item Touch ID, Semna asks Local Authentication
///   (`.deviceOwnerAuthentication`, Touch ID or login password) before every single read.
/// Both are tried in that order on every save, so a future build that gains the entitlement moves to the stronger
/// storage by itself. Reads and deletes look in both.
public final class SavedPINStore: @unchecked Sendable {
    public static let shared = SavedPINStore()
    /// Asks the person to prove they are at the Mac, and returns the context that proved it.
    public typealias Authenticator = @Sendable (_ reason: String) async throws -> LAContext?

    private let service: String
    private let authenticate: Authenticator

    public init(service: String = "app.semna.mac.pin", authenticate: @escaping Authenticator = SavedPINStore.deviceOwner) {
        self.service = service
        self.authenticate = authenticate
    }

    /// Touch ID, or the login password when Touch ID is unavailable or declined.
    public static let deviceOwner: Authenticator = { reason in
        let context = LAContext()
        try await context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: reason)
        return context
    }

    public enum Failure: Error, Equatable {
        /// The person cancelled Touch ID or the password prompt.
        case cancelled
        case notFound
        case keychain(OSStatus)
    }

    // MARK: Saving

    /// Saves or replaces the PIN for `key`. Call it only after the token accepted this PIN.
    public func save(_ pin: Data, for key: SavedPINKey, name: String, tokenLabel: String) throws {
        delete(key)
        var base = attributes(for: key)
        base[kSecValueData] = pin
        base[kSecAttrLabel] = "Semna: \(name)"
        base[kSecAttrDescription] = "Token PIN"
        base[kSecAttrComment] = tokenLabel
        base[kSecAttrSynchronizable] = false

        var error: Unmanaged<CFError>?
        if let access = SecAccessControlCreateWithFlags(nil, kSecAttrAccessibleWhenUnlockedThisDeviceOnly, .userPresence, &error) {
            var modern = base
            modern[kSecUseDataProtectionKeychain] = true
            modern[kSecAttrAccessControl] = access
            let status = SecItemAdd(modern as CFDictionary, nil)
            if status == errSecSuccess { return }
            // Anything other than the missing entitlement is a real failure worth reporting.
            if status != errSecMissingEntitlement { throw Failure.keychain(status) }
        }
        let status = SecItemAdd(base as CFDictionary, nil)
        guard status == errSecSuccess else { throw Failure.keychain(status) }
    }

    // MARK: Reading

    /// True when a PIN is saved for `key`. Reads attributes only, so it never prompts.
    public func contains(_ key: SavedPINKey) -> Bool {
        list().contains { $0.key == key }
    }

    /// Every saved PIN, newest first, without their values.
    public func list() -> [SavedPINEntry] {
        var out: [SavedPINEntry] = []
        for modern in [true, false] {
            var query: [CFString: Any] = [
                kSecClass: kSecClassGenericPassword, kSecAttrService: service,
                kSecReturnAttributes: true, kSecMatchLimit: kSecMatchLimitAll,
            ]
            if modern { query[kSecUseDataProtectionKeychain] = true }
            // Attributes only: a context that may not show UI keeps this from ever prompting.
            let silent = LAContext()
            silent.interactionNotAllowed = true
            query[kSecUseAuthenticationContext] = silent
            var result: CFTypeRef?
            guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess, let items = result as? [[String: Any]] else { continue }
            for item in items {
                guard let account = item[kSecAttrAccount as String] as? String, let key = SavedPINKey(account: account),
                      !out.contains(where: { $0.key == key }) else { continue }
                let label = item[kSecAttrLabel as String] as? String ?? ""
                out.append(SavedPINEntry(
                    key: key,
                    name: label.hasPrefix("Semna: ") ? String(label.dropFirst(7)) : label,
                    tokenLabel: item[kSecAttrComment as String] as? String ?? "",
                    created: item[kSecAttrCreationDate as String] as? Date))
            }
        }
        return out.sorted { ($0.created ?? .distantPast) > ($1.created ?? .distantPast) }
    }

    /// Asks for Touch ID or the login password, then returns the PIN. The caller wipes it after use.
    public func load(_ key: SavedPINKey, reason: String) async throws -> Data {
        guard contains(key) else { throw Failure.notFound }
        let context: LAContext?
        do {
            context = try await authenticate(reason)
        } catch let e as LAError where [.userCancel, .appCancel, .systemCancel, .userFallback, .notInteractive].contains(e.code) {
            throw Failure.cancelled
        }
        for modern in [true, false] {
            var query = attributes(for: key)
            query[kSecReturnData] = true
            query[kSecMatchLimit] = kSecMatchLimitOne
            if modern {
                query[kSecUseDataProtectionKeychain] = true
                // Already proven above, so the keychain does not ask a second time.
                if let context { query[kSecUseAuthenticationContext] = context }
            }
            var result: CFTypeRef?
            let status = SecItemCopyMatching(query as CFDictionary, &result)
            switch status {
            case errSecSuccess:
                guard let data = result as? Data else { throw Failure.notFound }
                return data
            case errSecItemNotFound, errSecMissingEntitlement: continue
            case errSecUserCanceled, errSecAuthFailed: throw Failure.cancelled
            default: throw Failure.keychain(status)
            }
        }
        throw Failure.notFound
    }

    // MARK: Deleting

    public func delete(_ key: SavedPINKey) {
        for modern in [true, false] {
            var query = attributes(for: key)
            if modern { query[kSecUseDataProtectionKeychain] = true }
            SecItemDelete(query as CFDictionary)
        }
    }

    /// Every PIN saved for a token, for example after its PIN was changed.
    public func delete(serial: String) {
        for entry in list() where entry.key.serial == serial { delete(entry.key) }
    }

    public func deleteAll() {
        for modern in [true, false] {
            var query: [CFString: Any] = [kSecClass: kSecClassGenericPassword, kSecAttrService: service]
            if modern { query[kSecUseDataProtectionKeychain] = true }
            SecItemDelete(query as CFDictionary)
        }
    }

    private func attributes(for key: SavedPINKey) -> [CFString: Any] {
        [kSecClass: kSecClassGenericPassword, kSecAttrService: service, kSecAttrAccount: key.account]
    }
}
