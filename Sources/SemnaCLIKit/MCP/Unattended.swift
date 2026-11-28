import Darwin
import Foundation
import Security
import SemnaCore

/// Signing without a person at the token. Off unless the operator gives every one of these settings, and
/// fenced so that one bad attempt stops all further ones until a human looks.
public struct UnattendedConfig: Sendable {
    /// The only certificate that may sign, lowercase hex SHA-256.
    public let certificateSHA256: String
    /// Where signed files go: an existing folder owned by this user with mode 0700.
    public let outputDir: String
    public let keychainService: String
    public let keychainAccount: String

    public static let lockName = "semna-unattended.lock"
    public var lockPath: String { outputDir + "/" + Self.lockName }

    /// Validates the four operator settings together. Missing or half given settings refuse to start.
    public static func parse(allow: Bool, certificate: String?, outputDir: String?, pinSource: String?) throws -> UnattendedConfig? {
        let given: [(String, Bool)] = [
            ("--allow-unattended-signing", allow), ("--certificate-sha256", certificate != nil),
            ("--output-dir", outputDir != nil), ("--pin-source", pinSource != nil),
        ]
        if given.allSatisfy({ !$0.1 }) { return nil }
        let missing = given.filter { !$0.1 }.map(\.0)
        guard missing.isEmpty else {
            throw CLIError.usage("Unattended signing needs all of --allow-unattended-signing, --certificate-sha256, --output-dir and --pin-source. Missing: \(missing.joined(separator: ", ")).")
        }
        let sha = certificate!.lowercased()
        guard sha.count == 64, sha.allSatisfy({ $0.isHexDigit }) else {
            throw CLIError.usage("--certificate-sha256 must be exactly 64 hex digits (see 'semna certs').")
        }
        let dir = try checkOutputDir(outputDir!)
        let (service, account) = try parsePinSource(pinSource!)
        return UnattendedConfig(certificateSHA256: sha, outputDir: dir, keychainService: service, keychainAccount: account)
    }

    static func checkOutputDir(_ path: String) throws -> String {
        guard path.hasPrefix("/") else { throw CLIError.usage("--output-dir must be an absolute path.") }
        var st = stat()
        guard lstat(path, &st) == 0 else { throw CLIError.usage("--output-dir does not exist: \(path)") }
        guard (st.st_mode & S_IFMT) == S_IFDIR else { throw CLIError.usage("--output-dir must be a real folder, not a link or file: \(path)") }
        guard st.st_uid == getuid() else { throw CLIError.usage("--output-dir must be owned by the user running semna: \(path)") }
        guard st.st_mode & 0o777 == 0o700 else {
            throw CLIError.usage(String(format: "--output-dir must have mode 0700 (it has %03o). Run: chmod 700 '%@'", Int(st.st_mode & 0o777), path))
        }
        guard let real = RootSet.realPath(path) else { throw CLIError.usage("--output-dir cannot be resolved: \(path)") }
        return real
    }

    /// `keychain:<service>:<account>`. The service may not contain a colon; the account may.
    static func parsePinSource(_ s: String) throws -> (String, String) {
        let prefix = "keychain:"
        guard s.hasPrefix(prefix) else { throw CLIError.usage("--pin-source must be keychain:<service>:<account>. No other source is accepted.") }
        let rest = s.dropFirst(prefix.count)
        guard let colon = rest.firstIndex(of: ":") else { throw CLIError.usage("--pin-source must be keychain:<service>:<account>.") }
        let service = String(rest[..<colon]), account = String(rest[rest.index(after: colon)...])
        guard !service.isEmpty, !account.isEmpty else { throw CLIError.usage("--pin-source needs both a service and an account.") }
        return (service, account)
    }
}

/// Reads the token PIN from the user's login keychain, at the moment it is needed.
public enum KeychainPIN {
    public static func read(service: String, account: String) throws -> Data {
        let query: [CFString: Any] = [
            kSecClass: kSecClassGenericPassword,
            kSecAttrService: service,
            kSecAttrAccount: account,
            kSecReturnData: true,
            kSecMatchLimit: kSecMatchLimitOne,
        ]
        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        guard status == errSecSuccess, let data = item as? Data, !data.isEmpty else {
            let why = status == errSecItemNotFound ? "no such keychain item" : (SecCopyErrorMessageString(status, nil) as String? ?? "status \(status)")
            throw ToolError("pin_unavailable", "The PIN could not be read from the keychain (\(why)). Nothing was signed.")
        }
        return data
    }
}

/// The stop file. Written before the token is touched and removed only after a signature is saved, so a
/// wrong PIN, a crash or any unclear failure leaves it in place and blocks further automatic attempts.
enum SigningLock {
    static func isPresent(_ config: UnattendedConfig) -> Bool {
        var st = stat()
        return lstat(config.lockPath, &st) == 0
    }

    static func acquire(_ config: UnattendedConfig, document: String) throws {
        let fd = open(config.lockPath, O_WRONLY | O_CREAT | O_EXCL | O_NOFOLLOW | O_CLOEXEC, 0o600)
        guard fd >= 0 else {
            throw ToolError("locked", "Unattended signing is stopped: \(config.lockPath) exists. A person must check what happened and delete it.")
        }
        let body = JSON.string(["state": "signing", "started": Format.isoString(Date()), "pid": Int(getpid()), "document": document], pretty: true) + "\n"
        _ = body.withCString { write(fd, $0, strlen($0)) }
        fsync(fd)
        close(fd)
    }

    /// Leaves the lock and records why, without secrets or document contents.
    static func keep(_ config: UnattendedConfig, document: String, reason: String, kind: String) {
        let body = JSON.string([
            "state": "stopped", "failed": Format.isoString(Date()), "pid": Int(getpid()), "document": document,
            "failure": kind, "reason": reason,
            "next_step": "Check the token and the document, then delete this file to allow unattended signing again.",
        ], pretty: true) + "\n"
        // Rewritten in place: the file already exists and stays in place either way.
        let fd = open(config.lockPath, O_WRONLY | O_TRUNC | O_NOFOLLOW | O_CLOEXEC)
        guard fd >= 0 else { return }
        _ = body.withCString { write(fd, $0, strlen($0)) }
        fsync(fd)
        close(fd)
    }

    static func release(_ config: UnattendedConfig) { unlink(config.lockPath) }
}
