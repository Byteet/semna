import AppIntents
import AppKit
import SemnaCore
import UniformTypeIdentifiers

// Shortcuts actions. None of them signs: signing needs the person in the app, looking at the document, typing the PIN.
// Titles and descriptions are translated in Resources/Localization/<lang>.lproj/Localizable.strings, because the system
// reads them from the app bundle without running Semna. Text built while an action runs uses tr() as the app does.

/// Opens Semna's Sign screen with the files queued, for the person to review and sign there.
struct SignWithSemnaIntent: AppIntent {
    static let title: LocalizedStringResource = "Sign with Semna"
    static let description = IntentDescription("Opens the files in Semna, ready to sign. You review each document and enter your PIN in Semna. This action never signs by itself.")
    static let openAppWhenRun = true

    @Parameter(title: "Files", supportedContentTypes: [.data])
    var files: [IntentFile]?

    static var parameterSummary: some ParameterSummary {
        Summary("Sign \(\.$files) with Semna")
    }

    @MainActor
    func perform() async throws -> some IntentResult {
        // Without files the Sign screen simply opens, ready for a document to be dropped or chosen.
        SystemRouter.handle(.sign(try (files ?? []).map(IntentFiles.localURL)))
        return .result()
    }
}

/// Checks the signatures in a file on this Mac, without going online, and returns a short verdict.
struct VerifySignaturesIntent: AppIntent {
    static let title: LocalizedStringResource = "Verify signatures"
    static let description = IntentDescription("Checks the signatures in a PDF, XML, P7S or P7M file on this Mac, without going online, and returns a short result.")

    @Parameter(title: "File", supportedContentTypes: [.data])
    var file: IntentFile

    @Parameter(title: "Show details in Semna", default: false)
    var showDetails: Bool

    static var parameterSummary: some ParameterSummary {
        Summary("Verify signatures in \(\.$file)") {
            \.$showDetails
        }
    }

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<String> & ProvidesDialog {
        let url = try IntentFiles.localURL(file)
        let text = await Self.summary(of: url)
        if showDetails {
            // Through LaunchServices, which brings Semna to the front even when Shortcuts started it in the background.
            let configuration = NSWorkspace.OpenConfiguration()
            configuration.activates = true
            _ = try? await NSWorkspace.shared.open(AppLink.verify(url).url, configuration: configuration)
        }
        return .result(value: text, dialog: "\(text)")
    }

    /// The short verdict for a file. Offline on purpose: an action in a shortcut should answer at once, and the
    /// Verify screen follows the revocation setting when the person opens the details.
    @MainActor
    static func summary(of url: URL) async -> String {
        let store = AppModel.shared.trustStore
        let outcome = await Task.detached(priority: .userInitiated) {
            Result { try DocumentVerifier.verify(file: url, trust: store, checkRevocation: false) }
        }.value
        switch outcome {
        case .success(let o): return VerificationSummary.text(o.reports)
        case .failure(let e): return e.message
        }
    }
}

/// Opens the signing history.
struct OpenHistoryIntent: AppIntent {
    static let title: LocalizedStringResource = "Open signing history"
    static let description = IntentDescription("Opens the list of documents signed with Semna on this Mac.")
    static let openAppWhenRun = true

    @MainActor
    func perform() async throws -> some IntentResult {
        SystemRouter.handle(.history)
        return .result()
    }
}

enum IntentFiles {
    /// The file on disk behind a Shortcuts file. A file that only exists as data, such as the output of an earlier
    /// action, is written to a private temporary folder first, under its own name.
    static func localURL(_ file: IntentFile) throws -> URL {
        if let url = file.fileURL, url.isFileURL { return url.standardizedFileURL }
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("Semna-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        let name = (file.filename as NSString).lastPathComponent
        let url = folder.appendingPathComponent(name.isEmpty || name == "." || name == ".." ? "document" : name)
        try file.data.write(to: url, options: .atomic)
        return url
    }
}

enum VerificationSummary {
    /// One line per signature, such as "Valid signature, signed by Ion Popescu on 28 November 2026 at 14:05".
    static func text(_ reports: [SignatureReport]) -> String {
        guard !reports.isEmpty else { return tr("verify.none") }
        return reports.map { r in
            guard let signer = r.signer?.displayName else { return "\(r.verdictTitle): \(r.verdictDetail)" }
            if let date = r.timestampedAt ?? r.signedAt {
                return tr("intent.verify.signedOn", r.verdictTitle, signer, Formatters.date(date, time: true))
            }
            return tr("intent.verify.signed", r.verdictTitle, signer)
        }.joined(separator: "\n")
    }
}
