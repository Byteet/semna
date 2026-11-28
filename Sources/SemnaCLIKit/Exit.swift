import Foundation
import SemnaCore

/// Process exit codes. Documented in docs/cli.md; keep both in step.
public enum ExitCode: Int32, CaseIterable, Sendable {
    /// Success. For `verify`, every signature is valid.
    case ok = 0
    /// Bad arguments, unreadable or unsuitable input, refused overwrite, or any other error.
    case usage = 1
    /// `verify`: a signature is invalid, untrusted or could not be fully checked, or there is none.
    case invalid = 2
    /// The PIN or password was wrong. Nothing is retried.
    case wrongPIN = 3
    /// The PIN (or PUK) is locked on the token.
    case pinLocked = 4
    /// No driver, no token, or the certificate or its key is not on a connected token.
    case noToken = 5
    /// The timestamp server or a revocation service could not be used.
    case network = 6
    /// The certificate cannot be used: expired, revoked, or not meant for this operation.
    case certificate = 7

    public var meaning: String {
        switch self {
        case .ok: "success; for verify, every signature is valid"
        case .usage: "usage or input error, refused overwrite, or other failure"
        case .invalid: "verify: a signature is invalid, untrusted, incomplete, or none was found"
        case .wrongPIN: "wrong PIN or password (never retried)"
        case .pinLocked: "PIN or PUK locked"
        case .noToken: "no driver, token, certificate or key found"
        case .network: "timestamp or revocation service failure"
        case .certificate: "certificate expired, revoked or not usable for this operation"
        }
    }
}

/// An error that ends the command with a specific exit code and message.
public struct CLIError: Error, CustomStringConvertible {
    public let code: ExitCode
    public let message: String
    /// Short stable identifier for JSON output, such as "wrong_pin".
    public let kind: String

    public init(_ code: ExitCode, _ message: String, kind: String? = nil) {
        self.code = code
        self.message = message
        self.kind = kind ?? CLIError.defaultKind(code)
    }

    public var description: String { message }

    static func defaultKind(_ code: ExitCode) -> String {
        switch code {
        case .ok: "ok"
        case .usage: "usage"
        case .invalid: "invalid"
        case .wrongPIN: "wrong_pin"
        case .pinLocked: "pin_locked"
        case .noToken: "no_token"
        case .network: "network"
        case .certificate: "certificate"
        }
    }

    public static func usage(_ message: String, kind: String? = nil) -> CLIError { CLIError(.usage, message, kind: kind) }

    /// Maps any error from SemnaCore or Foundation onto an exit code.
    public static func from(_ error: Error) -> CLIError {
        if let e = error as? CLIError { return e }
        let text = (error as? LocalizedError)?.errorDescription ?? "\(error)"
        guard let e = error as? SemnaError else {
            if let n = error as? NetFetch.Failure {
                switch n { case .connection(let s), .invalid(let s): return CLIError(.network, s) }
            }
            return CLIError(.usage, text, kind: "error")
        }
        switch e {
        case .wrongPIN(let hint):
            var msg = "Incorrect PIN. Nothing was signed and the PIN was not tried again."
            if hint == .finalTry { msg += " One more wrong entry locks the PIN." }
            else if hint == .low { msg += " Few attempts are left before the PIN locks." }
            return CLIError(.wrongPIN, msg)
        case .wrongPassword: return CLIError(.wrongPIN, text, kind: "wrong_password")
        case .pinLocked, .pukLocked: return CLIError(.pinLocked, text)
        case .tokenRemoved, .keyNotFound, .driverLoad, .pkcs11: return CLIError(.noToken, text)
        case .timestampFailed: return CLIError(.network, text, kind: "timestamp")
        case .revocationUnavailable: return CLIError(.network, text, kind: "revocation")
        case .certificateRevoked: return CLIError(.certificate, text, kind: "revoked")
        case .unsupportedKey: return CLIError(.certificate, text)
        case .notARecipient: return CLIError(.usage, text, kind: "not_a_recipient")
        default: return CLIError(.usage, text, kind: "error")
        }
    }
}
