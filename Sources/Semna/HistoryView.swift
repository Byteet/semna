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
    var signerName: String { record.signerName }
    /// Sorts the status column: websites, then problems first.
    var statusOrder: Int {
        if record.origin != nil { return 3 }
        switch status {
        case .changed: return 0
        case .missing: return 1
        case .unchanged: return 2
        case nil: return 4
        }
    }
}

/// Istoric: every signature as a sortable table, searched from the toolbar, with the selected record and its
/// actions in the inspector.
struct HistoryView: View {
    enum Filter: String, CaseIterable, Identifiable {
        case all, files, websites, attention
        var id: String { rawValue }
        var title: String { tr("layout.history.filter.\(rawValue)") }
    }

    @Environment(AppModel.self) private var model
    @State private var records: [SignatureRecord] = []
    @State private var statuses: [UUID: SignatureRecord.FileStatus] = [:]
    /// Search, filter, selection and order outlive the screen, so visiting another mode and coming back keeps them.
    @Bindable private var memory = HistoryMemory.shared
    @State private var confirmingClear = false
    @State private var error: String?

    private var visible: [HistoryRow] {
        let query = memory.search.trimmingCharacters(in: .whitespaces)
        let matched = query.isEmpty ? records : records.filter {
            [$0.documentName, $0.signerName, $0.format, $0.algorithm, $0.outputPath, $0.origin ?? ""].contains { $0.localizedStandardContains(query) }
        }
        return matched.filter { r in
            switch memory.filter {
            case .all: true
            case .files: r.origin == nil
            case .websites: r.origin != nil
            case .attention: r.origin == nil && (statuses[r.id] == .changed || statuses[r.id] == .missing)
            }
        }
        .map { HistoryRow(record: $0, status: statuses[$0.id]) }.sorted(using: memory.sort)
    }

    private var selectedRecords: [SignatureRecord] { records.filter { memory.selection.contains($0.id) } }

    var body: some View {
        Workbench {
            canvas
        } inspector: {
            inspector
        } footer: {
            footer
        }
        .searchable(text: $memory.search, placement: .toolbarPrincipal, prompt: Text(tr("history.search")))
        .task(id: model.historyRevision) { await reload() }
        .onChange(of: HistoryFocus.shared.entry) { applyFocus() }
        .confirmationDialog(tr("history.clear.title"), isPresented: $confirmingClear, titleVisibility: .visible) {
            Button(tr("history.clear"), role: .destructive) { change { try model.history.clear() } }
            Button(tr("common.cancel"), role: .cancel) {}
        } message: {
            Text(tr("history.clear.body"))
        }
    }

    // MARK: Canvas

    private var canvas: some View {
        VStack(alignment: .leading, spacing: 18) {
            CanvasHeading(title: tr("history.title"), subtitle: tr("history.subtitle")) {
                if !records.isEmpty {
                    HStack(spacing: 14) {
                        HistoryCount(count: visible.count)
                        Picker(tr("layout.history.filter"), selection: $memory.filter) {
                            ForEach(Filter.allCases) { Text($0.title).tag($0) }
                        }
                        .pickerStyle(.menu)
                        .labelsHidden()
                        .fixedSize()
                    }
                }
            }
            if !UserDefaults.standard.keepHistory { Notice(tone: .info, text: tr("history.off")) }
            if let error { Notice(tone: .danger, text: error) }
            if records.isEmpty {
                LinenSurface {
                    VStack(alignment: .leading, spacing: 14) {
                        CrossStitch(grid: Motif.romb, cell: 6)
                        Text(tr("history.empty.title")).font(.system(size: 24, weight: .medium, design: .serif)).foregroundStyle(Color.ink)
                        Text(tr("history.empty.body")).foregroundStyle(Color.wool).frame(maxWidth: 420, alignment: .leading).fixedSize(horizontal: false, vertical: true)
                        Button(tr("sign.title")) { model.section = .sign }.glassButtonStyle().controlSize(.large)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            } else {
                table
            }
        }
        .padding(.horizontal, 28)
        .padding(.top, 22)
        // The table's rows run on under the mode bar, so then the canvas keeps no margin at its foot.
        .padding(.bottom, records.isEmpty ? 16 : 0)
    }

    private var table: some View {
        Table(visible, selection: $memory.selection, sortOrder: $memory.sort) {
            TableColumn(tr("history.document"), value: \.documentName) { r in
                HStack(spacing: 8) {
                    Image(systemName: r.record.origin == nil ? "doc.text" : "globe").foregroundStyle(Color.wool).accessibilityHidden(true)
                    Text(r.documentName).lineLimit(1).truncationMode(.middle).help(r.record.outputPath)
                }
            }
            .width(min: 140, ideal: 190)
            TableColumn(tr("verify.signer"), value: \.signerName) { r in Text(r.signerName).lineLimit(1) }
                .width(min: 90, ideal: 120)
            TableColumn(tr("verify.format"), value: \.format) { r in Text(r.format).lineLimit(1).help(r.format) }
                .width(min: 64, ideal: 80)
            TableColumn(tr("history.date"), value: \.date) { r in Text(Formatters.compactDate(r.date)).lineLimit(1).monospacedDigit() }
                .width(min: dateColumnWidth, ideal: dateColumnWidth)
            TableColumn(tr("history.status"), value: \.statusOrder) { r in
                if let origin = r.record.origin {
                    Label(URL(string: origin)?.host ?? origin, systemImage: "globe").foregroundStyle(Color.wool).help(tr("history.sentToSite"))
                } else {
                    statusLabel(r.status)
                }
            }
            .width(min: 110, ideal: 130)
        }
        .tableStyle(.inset(alternatesRowBackgrounds: true))
        .scrollContentBackground(.hidden)
        // Not clipped: the rows run on under the mode bar at the foot of the window, and so does the panel.
        .background {
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .fill(Color.panel)
                .strokeBorder(Color.hairline)
                .ignoresSafeArea(edges: .bottom)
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

    /// Wide enough for the longest date and time the current language writes ("12/28/2026, 10:58 PM" in English,
    /// "28.12.2026, 22:58" in Romanian), so the time is never cut off.
    private var dateColumnWidth: CGFloat {
        let widest = Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: 28, hour: 22, minute: 58)) ?? Date()
        let font = NSFont.monospacedDigitSystemFont(ofSize: NSFont.systemFontSize, weight: .regular)
        let text = (Formatters.compactDate(widest) as NSString).size(withAttributes: [.font: font]).width
        // The cell's own padding on both sides, and room for the sort indicator in the header.
        return ceil(text) + 18
    }

    // MARK: Inspector

    @ViewBuilder
    private var inspector: some View {
        if selectedRecords.count == 1, let r = selectedRecords.first {
            InspectorSection(title: tr("layout.selected")) {
                Text(r.documentName).font(.system(size: 17, weight: .medium, design: .serif)).foregroundStyle(Color.ink).fixedSize(horizontal: false, vertical: true)
                if let origin = r.origin {
                    Label(URL(string: origin)?.host ?? origin, systemImage: "globe").foregroundStyle(Color.wool)
                    Hint(tr("history.sentToSite"))
                } else {
                    statusLabel(statuses[r.id])
                    if statuses[r.id] == .changed { Hint(tr("history.status.changed.help")) }
                }
            }
            InspectorSection(title: tr("layout.verify.details")) {
                VStack(alignment: .leading, spacing: 7) {
                    LabeledRow(label: tr("history.date"), value: Formatters.date(r.date, time: true), labelWidth: 96)
                    LabeledRow(label: tr("verify.signer"), value: r.signerName, labelWidth: 96)
                    LabeledRow(label: tr("cert.issuer"), value: r.issuerName, labelWidth: 96)
                    LabeledRow(label: tr("verify.format"), value: r.format, labelWidth: 96)
                    LabeledRow(label: tr("sign.algorithm"), value: r.algorithm, labelWidth: 96)
                    LabeledRow(label: tr("verify.timestamp"), value: r.timestamped ? tr("common.yes") : tr("common.no"), labelWidth: 96)
                    if r.origin == nil {
                        LabeledRow(label: tr("history.signedFile"), value: (r.outputPath as NSString).abbreviatingWithTildeInPath, labelWidth: 96)
                    }
                }
                .font(.callout)
            }
            InspectorSection(title: tr("layout.verify.actions"), divider: false) {
                VStack(spacing: 8) {
                    if r.origin == nil {
                        SecondaryAction(title: tr("verify.title"), symbol: "checkmark.seal") { model.verify(r.outputURL) }
                            .disabled(statuses[r.id] == .missing)
                        SecondaryAction(title: tr("common.reveal"), symbol: "folder") { NSWorkspace.shared.activateFileViewerSelecting([r.outputURL]) }
                            .disabled(statuses[r.id] == .missing)
                    }
                    SecondaryAction(title: tr("history.remove"), symbol: "minus.circle", role: .destructive) { change { try model.history.remove([r.id]) } }
                }
            }
        } else if selectedRecords.count > 1 {
            InspectorSection(title: tr("layout.selected"), divider: false) {
                Text(tr("layout.history.selected", selectedRecords.count)).foregroundStyle(Color.ink)
                SecondaryAction(title: tr("history.remove"), symbol: "minus.circle", role: .destructive) { change { try model.history.remove(memory.selection) } }
            }
        } else {
            InspectorSection(title: tr("layout.selected"), divider: false) {
                Hint(records.isEmpty ? tr("history.empty.body") : tr("layout.history.pick"))
                if !records.isEmpty {
                    LabeledRow(label: tr("layout.history.total"), value: "\(records.count)", labelWidth: 150)
                    LabeledRow(label: tr("layout.history.changed"), value: "\(records.filter { statuses[$0.id] == .changed }.count)", labelWidth: 150)
                    LabeledRow(label: tr("layout.history.forSites"), value: "\(records.filter { $0.origin != nil }.count)", labelWidth: 150)
                }
            }
        }
    }

    @ViewBuilder
    private var footer: some View {
        PrimaryAction(title: tr("history.export"), symbol: "square.and.arrow.up", isDefault: false, action: export)
            .disabled(visible.isEmpty)
        SecondaryAction(title: tr("history.clear"), role: .destructive) { confirmingClear = true }
            .disabled(records.isEmpty)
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
        case .missing: Label(tr("history.status.missing"), systemImage: "questionmark.circle").foregroundStyle(Color.wool)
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
        memory.filter = .all
        memory.search = r.documentName
        memory.selection = [id]
    }

    private func change(_ body: () throws -> Void) {
        do {
            try body()
            memory.selection = []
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

/// How many records are shown, beside the heading's title only while it fits there; the inspector keeps the totals.
private struct HistoryCount: View {
    let count: Int
    @Environment(\.canvasWidth) private var canvasWidth
    var body: some View {
        if canvasWidth > 680 {
            Text(tr("history.count", count)).font(.caption).foregroundStyle(Color.wool)
        }
    }
}

/// What History was showing, kept until the app quits.
@MainActor @Observable private final class HistoryMemory {
    static let shared = HistoryMemory()
    var search = ""
    var filter: HistoryView.Filter = .all
    var selection = Set<UUID>()
    var sort = [KeyPathComparator(\HistoryRow.date, order: .reverse)]
}
