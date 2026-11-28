import SemnaCore
import SwiftUI

/// A record plus its live file check. Status lives in the row so the table redraws when checks finish.
private struct HistoryRow: Identifiable {
    let record: SignatureRecord
    let status: SignatureRecord.FileStatus?
    var id: UUID { record.id }
    var date: Date { record.date }
    var documentName: String { record.documentName }
    var format: String { record.format }
    var algorithm: String { record.algorithm }
    var signerName: String { record.signerName }
}

struct HistoryView: View {
    @Environment(AppModel.self) private var model
    @State private var records: [SignatureRecord] = []
    @State private var statuses: [UUID: SignatureRecord.FileStatus] = [:]
    @State private var search = ""
    @State private var selection = Set<UUID>()
    @State private var sort = [KeyPathComparator(\HistoryRow.date, order: .reverse)]
    @State private var confirmingClear = false
    @State private var error: String?

    private var visible: [HistoryRow] {
        let query = search.trimmingCharacters(in: .whitespaces)
        let matched = query.isEmpty ? records : records.filter {
            [$0.documentName, $0.signerName, $0.format, $0.algorithm, $0.outputPath].contains { $0.localizedStandardContains(query) }
        }
        return matched.map { HistoryRow(record: $0, status: statuses[$0.id]) }.sorted(using: sort)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 6) {
                Text(tr("history.title")).font(.system(size: 30, weight: .medium, design: .serif))
                Text(tr("history.subtitle")).font(.title3).foregroundStyle(.secondary)
            }
            if !UserDefaults.standard.keepHistory { Notice(tone: .info, text: tr("history.off")) }
            if records.isEmpty {
                Card(padding: 44) {
                    VStack(spacing: 14) {
                        Image(systemName: "clock.arrow.circlepath").font(.system(size: 40, weight: .light)).foregroundStyle(Color.ink)
                        Text(tr("history.empty.title")).font(.system(size: 22, weight: .medium, design: .serif))
                        Text(tr("history.empty.body")).foregroundStyle(.secondary).multilineTextAlignment(.center).frame(maxWidth: 400)
                    }
                    .frame(maxWidth: .infinity)
                }
                Spacer()
            } else {
                HStack(spacing: 10) {
                    TextField(tr("history.search"), text: $search).textFieldStyle(.roundedBorder).frame(maxWidth: 300)
                    Text(tr("history.count", visible.count)).foregroundStyle(.secondary)
                    Spacer()
                    Button(tr("history.export"), action: export)
                    Button(tr("history.clear"), role: .destructive) { confirmingClear = true }
                }
                if let error { Notice(tone: .danger, text: error) }
                table
            }
        }
        .padding(32)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Color.canvas)
        .task(id: model.historyRevision) { await reload() }
        .onChange(of: HistoryFocus.shared.entry) { applyFocus() }
        .confirmationDialog(tr("history.clear.title"), isPresented: $confirmingClear, titleVisibility: .visible) {
            Button(tr("history.clear"), role: .destructive) { change { try model.history.clear() } }
            Button(tr("common.cancel"), role: .cancel) {}
        } message: {
            Text(tr("history.clear.body"))
        }
    }

    private var table: some View {
        Table(visible, selection: $selection, sortOrder: $sort) {
            TableColumn(tr("history.document"), value: \.documentName) { r in
                Text(r.documentName).lineLimit(1).truncationMode(.middle).help(r.record.outputPath)
            }
            .width(min: 130, ideal: 150)
            TableColumn(tr("history.date"), value: \.date) { r in Text(Formatters.compactDate(r.date)).lineLimit(1) }
                .width(min: 110, ideal: 120)
            TableColumn(tr("verify.format"), value: \.format) { r in Text(r.format) }
                .width(min: 70, ideal: 85)
            TableColumn(tr("sign.algorithm"), value: \.algorithm) { r in Text(r.algorithm) }
                .width(min: 100, ideal: 125)
            TableColumn(tr("verify.signer"), value: \.signerName) { r in Text(r.signerName).lineLimit(1) }
                .width(min: 90, ideal: 110)
            TableColumn(tr("history.status")) { r in
                if let origin = r.record.origin {
                    Label(URL(string: origin)?.host ?? origin, systemImage: "globe").foregroundStyle(.secondary).help(tr("history.sentToSite"))
                } else {
                    statusLabel(r.status)
                }
            }
                .width(min: 120, ideal: 130)
        }
        .contextMenu(forSelectionType: UUID.self) { ids in
            if let r = record(ids), r.origin == nil {
                Button(tr("verify.title")) { model.verify(r.outputURL) }.disabled(statuses[r.id] == .missing)
                Button(tr("common.reveal")) { NSWorkspace.shared.activateFileViewerSelecting([r.outputURL]) }.disabled(statuses[r.id] == .missing)
                Divider()
            }
            Button(tr("history.remove"), role: .destructive) { change { try model.history.remove(ids) } }.disabled(ids.isEmpty)
        } primaryAction: { ids in
            if let r = record(ids), r.origin == nil, statuses[r.id] != .missing { model.verify(r.outputURL) }
        }
    }

    private func record(_ ids: Set<UUID>) -> SignatureRecord? {
        guard ids.count == 1, let id = ids.first else { return nil }
        return records.first { $0.id == id }
    }

    @ViewBuilder
    private func statusLabel(_ status: SignatureRecord.FileStatus?) -> some View {
        switch status {
        case .unchanged: Label(tr("history.status.unchanged"), systemImage: "checkmark.circle.fill").foregroundStyle(Color.good).labelStyle(.titleAndIcon)
        case .changed: Label(tr("history.status.changed"), systemImage: "exclamationmark.triangle.fill").foregroundStyle(Color.caution).help(tr("history.status.changed.help"))
        case .missing: Label(tr("history.status.missing"), systemImage: "questionmark.circle").foregroundStyle(.secondary)
        case nil: ProgressView().controlSize(.small)
        }
    }

    private func reload() async {
        let list = model.history.records
        records = list
        applyFocus()
        let found = await Task.detached(priority: .utility) {
            Dictionary(uniqueKeysWithValues: list.map { ($0.id, $0.currentStatus()) })
        }.value
        statuses = found
    }

    /// Shows the record a Spotlight result points to: filtered by its name, and selected.
    private func applyFocus() {
        guard let id = HistoryFocus.shared.entry, let r = records.first(where: { $0.id == id }) else { return }
        HistoryFocus.shared.entry = nil
        search = r.documentName
        selection = [id]
    }

    private func change(_ body: () throws -> Void) {
        do {
            try body()
            selection = []
            model.historyRevision += 1
        } catch { self.error = error.message }
    }

    private func export() {
        guard let url = Panels.save(suggested: "semna-history.csv", directory: nil) else { return }
        let headers = [tr("history.date"), tr("history.document"), tr("history.signedFile"), tr("verify.format"), tr("sign.algorithm"), tr("verify.timestamp"), tr("verify.signer"), tr("cert.issuer"), tr("history.certHash"), tr("history.fileHash")]
        // The byte order mark makes Excel read Romanian and Cyrillic text correctly.
        let csv = "\u{FEFF}" + SignatureHistory.csv(visible.map(\.record), headers: headers, yes: tr("common.yes"), no: tr("common.no"))
        do { try Data(csv.utf8).write(to: url, options: .atomic) } catch { self.error = error.message }
    }
}
