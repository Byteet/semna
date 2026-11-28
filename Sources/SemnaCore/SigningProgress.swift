import Foundation

/// The stages a signature goes through, reported by the code doing the work as it starts each one, so the app
/// can say what is happening instead of showing a bare spinner. Not every signature passes every stage:
/// timestamps and long-term data only happen when asked for, and XAdES-C gathers its revocation data first.
public enum SigningStep: String, Sendable, CaseIterable {
    /// Opening a session with the token through its driver.
    case connecting
    /// Logging in with the PIN.
    case checkingPIN
    /// The token computes the signature.
    case signing
    /// Asking the timestamp server.
    case timestamp
    /// Fetching revocation data (OCSP, CRL) for long-term validation.
    case longTerm
    /// Writing the result.
    case saving
}

/// Receives steps from whatever thread the signing runs on. Callers hop to their own queue.
public typealias SigningProgress = @Sendable (SigningStep) -> Void
