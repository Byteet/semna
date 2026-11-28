import Foundation
import SemnaCore
import SwiftUI

extension AppModel {
    /// A callback for SemnaCore that shows each signing stage in the PIN sheet. Safe to call from any thread.
    func stepReporter() -> SigningProgress {
        { step in
            #if DEBUG
            if ProcessInfo.processInfo.environment["SEMNA_PRINT_STEPS"] != nil { fputs("step \(step.rawValue)\n", stderr) }
            #endif
            Task { @MainActor in AppModel.shared.signStep = step }
        }
    }

    func clearSigningStatus() {
        signStep = nil
        signFile = nil
        signProgress = nil
    }
}

/// The current signing stage in words, with a spinner or a batch's progress bar.
struct SigningStepLabel: View {
    let step: SigningStep?
    var file: (index: Int, total: Int)? = nil
    var progress: Double? = nil

    var body: some View {
        HStack(spacing: 8) {
            if let progress {
                ProgressView(value: progress).frame(width: 90)
            } else {
                ProgressView().controlSize(.small)
            }
            VStack(alignment: .leading, spacing: 1) {
                Text(step.map { tr("step.\($0.rawValue)") } ?? tr("sign.working"))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .contentTransition(.opacity)
                if let file, file.total > 1 {
                    Text(tr("step.file", file.index, file.total)).font(.caption).foregroundStyle(.tertiary).monospacedDigit()
                }
            }
            .animation(.easeOut(duration: 0.15), value: step)
        }
        .accessibilityElement(children: .combine)
    }
}

/// The optional folder that gets a copy of every file Semna signs. Reads the setting each time, from any thread.
enum SignedCopyFolder {
    static var current: URL? { UserDefaults.standard.signedCopiesFolder.map { URL(fileURLWithPath: $0, isDirectory: true) } }

    /// Copies each file and returns a sentence for the person when something could not be copied. A failure here
    /// never touches the signature itself, which is already saved.
    static func copy(_ files: [URL]) -> String? {
        guard let folder = current else { return nil }
        for file in files {
            do {
                try SignedCopies.copy(file, into: folder)
            } catch {
                return tr("copies.failed", folder.lastPathComponent, error.message)
            }
        }
        return nil
    }
}

/// The Settings row that chooses the folder.
struct SignedCopiesSetting: View {
    @AppStorage("signedCopiesFolder") private var folder = ""

    var body: some View {
        LabeledContent(tr("copies.title")) {
            HStack {
                Text(folder.isEmpty ? tr("copies.none") : (folder as NSString).abbreviatingWithTildeInPath)
                    .lineLimit(1).truncationMode(.middle).foregroundStyle(.secondary)
                Button(tr("copies.choose")) {
                    if let url = Panels.open(directories: true, directory: folder.isEmpty ? nil : URL(fileURLWithPath: folder)).first {
                        folder = url.path
                    }
                }
                if !folder.isEmpty {
                    Button(tr("settings.folder.clear")) { folder = "" }
                }
            }
        }
        Text(tr("copies.hint")).font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
    }
}
