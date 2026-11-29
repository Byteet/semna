import Foundation

/// Errors surfaced to the UI. `key` is resolved against the localization table by the app.
public enum SemnaError: Error, Equatable {
    case driverLoad(String)
    case pkcs11(String, UInt)
    case wrongPIN(attemptsLeft: AttemptsHint)
    case pinLocked
    case pukLocked
    case pinLength
    case pinRejected
    case tokenRemoved
    case keyNotFound
    case unsupportedKey
    case pdfEncrypted
    case pdfCertified
    case pdfMalformed(String)
    case signatureMalformed(String)
    case wrongPassword
    case legacyEncryption
    case notARecipient
    case malformedFile(String)
    case timestampFailed(String)
    case certificateRevoked(String)
    case revocationUnavailable
    case onlySignature
    case counterSigned
    case cannotCounterSign
    /// A detached XML signature names a file that was not supplied.
    case signedFileNeeded(String)
    case refused(String)
    case io(String)
}

public enum AttemptsHint: Equatable, Sendable {
    case unknown, low, finalTry
}

extension SemnaError: LocalizedError {
    public var errorDescription: String? {
        switch self {
        case .driverLoad(let s): return "Driver could not be loaded: \(s)"
        case .pkcs11(let f, let rv): return "\(f) failed (\(PKCS11.name(of: rv)))"
        case .wrongPIN: return "Incorrect PIN."
        case .pinLocked: return "This PIN is locked."
        case .pukLocked: return "The PUK is locked."
        case .pinLength: return "The PIN length is not accepted by this token."
        case .pinRejected: return "The token refused this new PIN."
        case .tokenRemoved: return "The token was removed."
        case .keyNotFound: return "The private key for this certificate was not found on the token."
        case .unsupportedKey: return "Only RSA keys are supported."
        case .pdfEncrypted: return "This PDF is password protected. Remove the protection first."
        case .pdfCertified: return "This PDF is certified and does not allow further signatures."
        case .pdfMalformed(let s): return "This PDF could not be read: \(s)"
        case .signatureMalformed(let s): return "The signature could not be read: \(s)"
        case .wrongPassword: return "Incorrect password, or the file is damaged."
        case .legacyEncryption: return "This file uses a legacy MoldSign format (3DES, DES or RC2) that is not supported."
        case .notARecipient: return "This file was not encrypted for the selected certificate."
        case .malformedFile(let s): return "The file could not be read: \(s)"
        case .timestampFailed(let s): return "The timestamp server failed: \(s)"
        case .certificateRevoked(let s): return "This certificate has been revoked: \(s)"
        case .revocationUnavailable: return "Revocation data could not be obtained."
        case .onlySignature: return "This is the only signature in the file, so it cannot be removed."
        case .counterSigned: return "Someone has counter-signed this signature, so it cannot be removed."
        case .cannotCounterSign: return "This signature has a timestamp but no identifier, so it cannot be counter-signed without damaging it."
        case .signedFileNeeded(let name): return "The signed file \(name) is needed to check this signature."
        case .refused(let s): return s
        case .io(let s): return s
        }
    }
}
