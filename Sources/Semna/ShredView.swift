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
        Page(title: tr("shred.title"), subtitle: tr("shred.subtitle")) {
            if let deleted {
                Card {
                    Verdict(symbol: "checkmark.circle.fill", color: .good, title: tr("shred.done"), detail: tr("shred.done.body", deleted))
                }
                Button(tr("common.chooseAnother")) { self.deleted = nil }.buttonStyle(.bordered)
            } else if let file {
                Card {
                    VStack(alignment: .leading, spacing: 18) {
                        HStack {
                            FileChip(url: file)
                            Button(tr("common.chooseAnother")) { self.file = nil }.buttonStyle(.bordered).disabled(progress != nil)
                        }
                        Divider()
                        HStack(spacing: 12) {
                            Text(tr("shred.method")).foregroundStyle(.secondary)
                            Picker("", selection: $algorithm) {
                                ForEach(ShredAlgorithm.allCases) { Text(tr("shred.\($0.rawValue)")).tag($0) }
                            }
                            .labelsHidden()
                            .fixedSize()
                        }
                        if algorithm == .random {
                            Stepper(tr("shred.passes", passes), value: $passes, in: 1...35).frame(maxWidth: 240)
                        }
                        Notice(tone: .info, text: tr("shred.ssd"))
                        if let error { Notice(tone: .danger, text: error) }
                        if let progress { ProgressView(value: progress) }
                        HStack {
                            Spacer()
                            Button(tr("shred.button"), role: .destructive) { confirming = true }
                                .buttonStyle(.borderedProminent)
                                .tint(.danger)
                                .controlSize(.large)
                                .disabled(progress != nil)
                        }
                    }
                }
                .confirmationDialog(tr("shred.confirm.title", file.lastPathComponent), isPresented: $confirming, titleVisibility: .visible) {
                    Button(tr("shred.button"), role: .destructive, action: run)
                    Button(tr("common.cancel"), role: .cancel) {}
                } message: {
                    Text(tr("shred.confirm.body"))
                }
            } else {
                DropZone(symbol: "flame", hint: tr("shred.drop.hint")) { file = $0.first }
            }
        }
        .onAppear { if let f = model.takePendingFiles().first { file = f } }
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
