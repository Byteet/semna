import SemnaCore
import SwiftUI

struct ShredView: View {
    @Environment(AppModel.self) private var model
    @State private var file: URL?
    @State private var algorithm: ShredAlgorithm = .dod3
    @State private var passes = 3
    @State private var confirming = false
    @State private var progress: Double?
    @State private var error: String?
    @State private var deleted: String?

    var body: some View {
        Workbench {
            canvas
        } inspector: {
            inspector
        } footer: {
            footer
        }
        .onAppear { if let f = model.takePendingFiles().first { file = f } }
        .confirmationDialog(tr("shred.confirm.title", file?.lastPathComponent ?? ""), isPresented: $confirming, titleVisibility: .visible) {
            Button(tr("shred.button"), role: .destructive, action: run)
            Button(tr("common.cancel"), role: .cancel) {}
        } message: {
            Text(tr("shred.confirm.body"))
        }
    }

    private var canvas: some View {
        VStack(alignment: .leading, spacing: 18) {
            CanvasHeading(title: tr("shred.title"), subtitle: tr("shred.subtitle"))
            if let deleted {
                Verdict(symbol: "checkmark.circle.fill", color: .good, title: tr("shred.done"), detail: tr("shred.done.body", deleted))
                Spacer(minLength: 0)
            } else if let file {
                FileSheet(url: file, onRemove: progress == nil ? { self.file = nil } : nil) {
                    if let progress {
                        ProgressView(value: progress).frame(maxWidth: 260).accessibilityLabel(tr("shred.button"))
                    } else {
                        SheetStatus(text: tr("layout.shred.will"), symbol: "flame", tone: .danger)
                    }
                }
                Spacer(minLength: 0)
            } else {
                FileDropSurface(title: tr("layout.shred.dropTitle"), message: tr("layout.shred.dropBody")) { file = $0.first }
            }
        }
        .padding(.horizontal, 28)
        .padding(.top, 22)
        .padding(.bottom, 20)
    }

    @ViewBuilder
    private var inspector: some View {
        InspectorSection(title: tr("shred.method")) {
            Picker(tr("shred.method"), selection: $algorithm) {
                ForEach(ShredAlgorithm.allCases) { Text(tr("shred.\($0.rawValue)")).tag($0) }
            }
            .pickerStyle(.menu)
            .labelsHidden()
            if algorithm == .random {
                Stepper(tr("shred.passes", passes), value: $passes, in: 1...35)
            }
        }
        InspectorSection(divider: error != nil) {
            Notice(tone: .info, text: tr("shred.ssd"))
        }
        if let error { InspectorSection(divider: false) { Notice(tone: .danger, text: error) } }
    }

    @ViewBuilder
    private var footer: some View {
        if deleted != nil {
            PrimaryAction(title: tr("common.chooseAnother"), symbol: "plus") { deleted = nil }
        } else {
            PrimaryAction(title: tr("shred.button"), symbol: "flame", role: .destructive, tint: .danger, isDefault: false) { confirming = true }
                .disabled(file == nil || progress != nil)
        }
    }

    private func run() {
        guard let target = file else { return }
        error = nil
        progress = 0
        let algo = algorithm, count = passes
        Task {
            let outcome = await Task.detached(priority: .userInitiated) { () -> Result<Void, Error> in
                Result {
                    try Shredder.shred(target, algorithm: algo, randomCount: count) { p in
                        Task { @MainActor in progress = p }
                    }
                }
            }.value
            progress = nil
            switch outcome {
            case .success:
                deleted = target.lastPathComponent
                file = nil
            case .failure(let e):
                error = e.message
            }
        }
    }
}
