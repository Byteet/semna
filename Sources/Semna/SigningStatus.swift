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

/// The signing steps as a short list joined by a running stitch, above the Sign button. Before signing it shows
/// what will happen, while signing it follows SemnaCore's reports, and afterwards every step is ticked.
struct SigningSteps: View {
    let steps: [SigningStep]
    let current: SigningStep?
    var finished = false
    var file: (index: Int, total: Int)? = nil
    var progress: Double? = nil
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.workbenchCompact) private var compact

    private func state(_ step: SigningStep) -> StepState {
        if finished { return .done }
        guard let current, let at = steps.firstIndex(of: current), let mine = steps.firstIndex(of: step) else { return .waiting }
        return mine < at ? .done : (mine == at ? .active : .waiting)
    }
    enum StepState { case waiting, active, done }

    /// Hidden until something happens: the steps appear when signing starts and stay ticked once it is done.
    var body: some View {
        if !compact, current != nil || finished { list.transition(.opacity) }
    }

    private var list: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(steps.enumerated()), id: \.element) { i, step in
                let s = state(step)
                HStack(spacing: 10) {
                    marker(s).frame(width: 14, height: 14)
                    Text(s == .active ? tr("step.\(step.rawValue)") : tr("layout.step.\(step.rawValue)"))
                        .font(.callout.weight(s == .active ? .semibold : .regular))
                        .foregroundStyle(s == .waiting ? Color.wool : Color.ink)
                        .lineLimit(1)
                    Spacer(minLength: 0)
                }
                .frame(height: 19)
                .accessibilityElement(children: .combine)
                .accessibilityValue(s == .done ? tr("layout.step.done") : (s == .active ? tr("layout.step.active") : ""))
                if i < steps.count - 1 {
                    RunningStitchLine(color: s == .done ? .good : Color.wool.opacity(0.5))
                        .frame(width: 14, height: 6)
                }
            }
            if let file, file.total > 1, !finished {
                HStack(spacing: 8) {
                    if let progress { ProgressView(value: progress).frame(maxWidth: 140) }
                    Text(tr("step.file", file.index, file.total)).font(.caption).foregroundStyle(Color.wool).monospacedDigit()
                }
                .padding(.top, 8)
            }
        }
        .animation(reduceMotion ? nil : .easeOut(duration: 0.15), value: current)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(tr("layout.steps"))
    }

    @ViewBuilder
    private func marker(_ s: StepState) -> some View {
        switch s {
        case .done:
            Image(systemName: "checkmark.circle.fill").font(.system(size: 13)).foregroundStyle(Color.good)
        case .active:
            if reduceMotion {
                Circle().fill(Color.stitch).frame(width: 10, height: 10)
            } else {
                ProgressView().controlSize(.mini)
            }
        case .waiting:
            Circle().strokeBorder(Color.wool.opacity(0.7), lineWidth: 1.2).frame(width: 10, height: 10)
        }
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
