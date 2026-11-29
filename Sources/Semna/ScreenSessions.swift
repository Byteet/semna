import Foundation
import PDFKit
import SemnaCore
import SwiftUI

// What each file screen is working on, kept by AppModel rather than by the screen's view. A screen's view goes away
// when another mode is chosen, so its own @State would lose the queued files, a signature finishing in the
// background, or a verification still running.

@MainActor
@Observable
final class SignSession {
    var files: [URL] = []
    var document: PDFDocument?
    var result: URL?
    var batchResults: [PDFBatch.Result]?
    var batchNote: String?
    var error: String?
    var selectedCert: Data?
    var algorithm: SignatureAlgorithm?
    var useTimestamp: Bool = true
    /// Keeps a PDF signature checkable after the certificate services are gone. MoldSign always adds this.
    var longTerm: Bool = true
    var completeReferences: Bool = false
    var resultNote: String?
    var visible: Bool = true
    var reason: String = UserDefaults.standard.string(forKey: "defaultReason") ?? tr("stamp.reason.default")
    var location: String = UserDefaults.standard.string(forKey: "defaultLocation") ?? "Moldova"
    var fileFormat: SignView.FileFormat = .xades
    /// A PDF defaults to a signature inside the PDF, and can use a separate signature file instead.
    var pdfFormat: SignView.FileFormat = .pades
    var combineBatch: Bool = false
    var packaging: XAdES.Packaging = .detached
    var cadesPackaging: CAdES.Packaging = .detached
    var existingSignature: URL?
    var stampPage: Int = 0
    var stampRect: CGRect = .zero
    /// False when PDFKit and Semna's own reader see different pages in the open PDF, so no stamp is offered.
    var pagesAgree: Bool = true
    /// Certificates that have already signed the open PDF.
    var existingSigners: [Certificate] = []
}

@MainActor
@Observable
final class VerifySession {
    var file: URL?
    var reports: [SignatureReport] = []
    var extra: [String: Data] = [:]
    var error: String?
    var checking: Bool = false
    var carriesContent: Bool = false
    var selected: Int?
    var checkedAt: Date = Date()
    /// The check whose result the screen waits for. A result from any other is dropped.
    var check: UUID?
}

@MainActor
@Observable
final class ProtectSession {
    var mode: ProtectView.Mode = .encrypt
    var method: ProtectView.Method = .password
    var file: URL?
    var recipientFile: Certificate?
    var selected: Data?
    var error: String?
    var working: Bool = false
    var result: URL?
}

@MainActor
@Observable
final class ShredSession {
    var file: URL?
    var algorithm: ShredAlgorithm = .dod3
    var passes: Int = 3
    var progress: Double?
    var error: String?
    var deleted: String?
}
