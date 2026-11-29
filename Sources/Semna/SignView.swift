import PDFKit
import SemnaCore
import SwiftUI

/// Sign: the documents lie on the canvas as sheets of paper (or as the open PDF, where the stamp is placed), and
/// the inspector holds the token, the format and options, the signing steps and the Sign button.
struct SignView: View {
    enum Mode { case pdf, batch, files }
    enum FileFormat: Hashable { case pades, xades, cades }

    @Environment(AppModel.self) private var model
    /// What this screen is working on. Kept by the model, so it survives switching to another screen and back,
    /// and work that finishes meanwhile (a signature, a check) still lands here.
    @Bindable private var session = AppModel.shared.signSession
    private var files: [URL] { get { session.files } nonmutating set { session.files = newValue } }
    private var document: PDFDocument? { get { session.document } nonmutating set { session.document = newValue } }
    private var result: URL? { get { session.result } nonmutating set { session.result = newValue } }
    private var batchResults: [PDFBatch.Result]? { get { session.batchResults } nonmutating set { session.batchResults = newValue } }
    private var batchNote: String? { get { session.batchNote } nonmutating set { session.batchNote = newValue } }
    private var error: String? { get { session.error } nonmutating set { session.error = newValue } }
    private var selectedCert: Data? { get { session.selectedCert } nonmutating set { session.selectedCert = newValue } }
    private var algorithm: SignatureAlgorithm? { get { session.algorithm } nonmutating set { session.algorithm = newValue } }
    private var useTimestamp: Bool { get { session.useTimestamp } nonmutating set { session.useTimestamp = newValue } }
    private var longTerm: Bool { get { session.longTerm } nonmutating set { session.longTerm = newValue } }
    private var completeReferences: Bool { get { session.completeReferences } nonmutating set { session.completeReferences = newValue } }
    private var resultNote: String? { get { session.resultNote } nonmutating set { session.resultNote = newValue } }
    private var visible: Bool { get { session.visible } nonmutating set { session.visible = newValue } }
    private var reason: String { get { session.reason } nonmutating set { session.reason = newValue } }
    private var location: String { get { session.location } nonmutating set { session.location = newValue } }
    private var fileFormat: SignView.FileFormat { get { session.fileFormat } nonmutating set { session.fileFormat = newValue } }
    private var pdfFormat: SignView.FileFormat { get { session.pdfFormat } nonmutating set { session.pdfFormat = newValue } }
    private var combineBatch: Bool { get { session.combineBatch } nonmutating set { session.combineBatch = newValue } }
    private var packaging: XAdES.Packaging { get { session.packaging } nonmutating set { session.packaging = newValue } }
    private var cadesPackaging: CAdES.Packaging { get { session.cadesPackaging } nonmutating set { session.cadesPackaging = newValue } }
    private var existingSignature: URL? { get { session.existingSignature } nonmutating set { session.existingSignature = newValue } }
    private var stampPage: Int { get { session.stampPage } nonmutating set { session.stampPage = newValue } }
    private var stampRect: CGRect { get { session.stampRect } nonmutating set { session.stampRect = newValue } }
    private var existingSigners: [Certificate] { get { session.existingSigners } nonmutating set { session.existingSigners = newValue } }

    @State private var dropTargeted = false

    private var allPDF: Bool { !files.isEmpty && files.allSatisfy { $0.pathExtension.lowercased() == "pdf" } }
    private var mode: Mode {
        if files.count == 1, document != nil { return pdfFormat == .pades ? .pdf : .files }
        return allPDF && files.count > 1 && !combineBatch ? .batch : .files
    }
    private var effectiveAlgorithm: SignatureAlgorithm {
        let options = SignatureAlgorithm.available(pss: chosen?.token.supportsPSS ?? false)
        if let algorithm, options.contains(algorithm) { return algorithm }
        return options.contains(model.preferredAlgorithm) ? model.preferredAlgorithm : .standard
    }
    private var finished: Bool { result != nil || batchResults != nil }

    var body: some View {
        Workbench {
            canvas
        } inspector: {
            if finished { finishedInspector } else { inspector }
        } footer: {
            footer
        }
        .onAppear {
            // Nothing on the canvas yet: the defaults from Settings may have changed since this screen was last open.
            if files.isEmpty {
                reason = UserDefaults.standard.string(forKey: "defaultReason") ?? tr("stamp.reason.default")
                location = UserDefaults.standard.string(forKey: "defaultLocation") ?? "Moldova"
            }
            consumePending()
        }
        .onChange(of: model.pendingFiles) { consumePending() }
        // Files that arrived while a signature was running wait for it, so they never replace the work it reports to.
        .onChange(of: model.pinRequest == nil) { consumePending() }
        .onChange(of: Lang.current) {
            // The built-in reason follows the language. Anything the user typed is left alone.
            if Strings.table["stamp.reason.default"]?.contains(reason) == true { reason = tr("stamp.reason.default") }
        }
        .onChange(of: model.signingCertificates.map(\.certificate.id)) { _, ids in
            if let s = selectedCert, !ids.contains(s) { selectedCert = nil }
        }
    }

    private func consumePending() {
        guard model.pinRequest == nil else { return }
        let urls = model.takePendingFiles()
        if !urls.isEmpty { reset(); load(urls) }
        #if DEBUG
        if ProcessInfo.processInfo.environment["SEMNA_NO_TSA"] != nil { useTimestamp = false }
        // Development: signs the opened files at once (with SEMNA_SAVE_TO standing in for the save panel).
        if !urls.isEmpty, ProcessInfo.processInfo.environment["SEMNA_AUTOSIGN"] != nil {
            Task { @MainActor in
                while chosen == nil { try? await Task.sleep(for: .milliseconds(200)) }
                sign()
            }
        }
        #endif
    }

    private func reset() {
        // A stamp turned off only because the last PDF could not be read reliably comes back for the next one.
        if !session.pagesAgree { session.pagesAgree = true; visible = true }
        files = []; document = nil; result = nil; resultNote = nil; batchResults = nil; batchNote = nil; error = nil; existingSignature = nil; combineBatch = false; pdfFormat = .pades
    }

    private func load(_ urls: [URL]) {
        error = nil
        if urls.count == 1, urls[0].pathExtension.lowercased() == "pdf" {
            guard let d = PDFDocument(url: urls[0]) else {
                error = SemnaError.pdfMalformed("PDFKit").message
                return
            }
            if d.isEncrypted {
                error = SemnaError.pdfEncrypted.message
                return
            }
            document = d
            stampPage = 0
            let data = try? Data(contentsOf: urls[0])
            existingSigners = data.map(PDFVerifier.existingSigners) ?? []
            // The stamp is shown with PDFKit and placed with Semna's own reader. Where they disagree, none is offered.
            session.pagesAgree = data.map { WebsiteStampPlacement.pagesAgree($0, d) } ?? false
            if !session.pagesAgree { visible = false }
            if let page = d.page(at: 0) {
                let b = page.bounds(for: .mediaBox)
                stampRect = CGRect(x: b.maxX - PDFSigner.stampSize.width - 36, y: b.minY + 36, width: PDFSigner.stampSize.width, height: PDFSigner.stampSize.height)
            }
        } else {
            document = nil
        }
        files = urls
    }

    /// More files dropped or chosen while some are already on the canvas.
    private func add(_ urls: [URL]) {
        let more = urls.filter { $0.isFileURL && !files.contains($0) }
        guard !more.isEmpty else { return }
        if finished { reset() }
        if files.isEmpty { load(more); return }
        files.append(contentsOf: more)
        document = nil
    }

    private func remove(_ url: URL) {
        files.removeAll { $0 == url }
        if files.isEmpty { reset() } else if files.count == 1 { load(files) }
    }

    // MARK: Canvas

    private var canvas: some View {
        VStack(alignment: .leading, spacing: 18) {
            CanvasHeading(title: tr("sign.title"), subtitle: subtitle) {
                if !files.isEmpty, !finished {
                    HStack(spacing: 8) {
                        Button(tr("layout.clear")) { reset() }
                        Button {
                            add(Panels.open(multiple: true))
                        } label: { Label(tr("sign.addFiles"), systemImage: "plus") }
                    }
                    .glassButtonStyle()
                    .controlSize(.regular)
                }
            }
            canvasBody
        }
        .padding(.horizontal, 28)
        .padding(.top, 22)
        // Sheets in a list run on under the mode bar, so then the canvas keeps no margin at its foot.
        .padding(.bottom, canvasScrolls ? 0 : 20)
    }

    /// Whether the canvas shows a scrolling list of sheets (several files, or the results of a batch).
    private var canvasScrolls: Bool {
        if batchResults != nil { return true }
        if result != nil || files.isEmpty { return false }
        return !(document != nil && mode == .pdf)
    }

    private var subtitle: String? {
        // Once signed, the verdict below says it all.
        if finished { return nil }
        if files.isEmpty { return tr("sign.subtitle") }
        switch mode {
        case .pdf: return tr("layout.sign.pdfSubtitle")
        case .batch: return tr("sign.batch.subtitle", files.count)
        case .files: return files.count > 1 ? tr("sign.files.subtitle") : tr("layout.sign.fileSubtitle")
        }
    }

    @ViewBuilder
    private var canvasBody: some View {
        if let batchResults {
            batchResultSheets(batchResults)
        } else if let result {
            HStack(alignment: .top, spacing: 28) {
                // The signed document itself, large, like the page just lifted off the token.
                FileThumbnail(url: result, width: 210)
                    .rotationEffect(.degrees(-1.2))
                    .padding(.top, 6)
                VStack(alignment: .leading, spacing: 14) {
                    Verdict(symbol: "checkmark.seal.fill", color: .good, title: tr("sign.done"), detail: tr("layout.sign.signedSubtitle"), size: 24)
                    FileSheet(url: result) {
                        SheetStatus(text: tr("layout.sign.signedWith", chosen?.certificate.certificate.displayName ?? ""), symbol: "signature", tone: .good)
                    }
                    if let resultNote { Notice(tone: .caution, text: resultNote) }
                }
                .frame(maxWidth: 520, alignment: .leading)
                Spacer(minLength: 0)
            }
        } else if files.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                if model.tokens.isEmpty {
                    FileDropSurface(title: tr("token.empty.title"), message: tr("layout.sign.connectBody"), buttonTitle: tr("layout.chooseFiles"), allowsMultiple: true, showsToken: true, onFiles: load) {
                        CheckDriversButton()
                    }
                } else {
                    FileDropSurface(title: tr("layout.sign.dropTitle"), message: tr("layout.sign.dropBody"), buttonTitle: tr("layout.chooseFiles"), allowsMultiple: true, onFiles: load)
                }
                if let error { Notice(tone: .danger, text: error) }
            }
        } else if let document, mode == .pdf, let file = files.first {
            // The page at its own proportions, left-aligned like a sheet on the table, with the file's own sheet
            // beside it. Further pages scroll up underneath.
            HStack(alignment: .top, spacing: 20) {
                StampPlacementView(document: document, content: stampContent, showStamp: visible, page: $session.stampPage, rect: $session.stampRect)
                    .aspectRatio(pageAspect(document), contentMode: .fit)
                    .overlay(Rectangle().strokeBorder(Color.hairline))
                    .shadow(color: Brand.cardShadow.opacity(0.12), radius: 3, y: 2)
                    .accessibilityLabel(tr("layout.sign.preview"))
                    .layoutPriority(1)
                VStack(alignment: .leading, spacing: 12) {
                    FileSheet(url: file, onRemove: { reset() }) { stampStatus(for: file) }
                    if document.pageCount > 1 {
                        Hint(tr("layout.sign.pages", document.pageCount))
                    }
                }
                .frame(minWidth: 220, maxWidth: 380, alignment: .topLeading)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .dropDestination(for: URL.self) { urls, _ in add(urls); return true }
        } else {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 10) {
                    ForEach(files, id: \.self) { f in
                        FileSheet(url: f, onRemove: { remove(f) }) { stampStatus(for: f) }
                    }
                    if let existingSignature {
                        FileSheet(url: existingSignature, onRemove: { self.existingSignature = nil }) {
                            SheetStatus(text: tr("sign.cosign"), symbol: "signature")
                        }
                    }
                }
                .padding(.bottom, 8)
            }
            .scrollContentBackground(.hidden)
            .overlay(alignment: .top) {
                // A floating hint while files are dragged over the sheets.
                if dropTargeted {
                    Label(tr("layout.drop.add"), systemImage: "plus.circle.fill")
                        .font(.callout.weight(.medium))
                        .foregroundStyle(Color.ink)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 9)
                        .floatingGlass(in: Capsule(), tint: Color.wax.opacity(0.25))
                        .padding(.top, 10)
                        .transition(.opacity)
                        .allowsHitTesting(false)
                }
            }
            .animation(.easeOut(duration: 0.15), value: dropTargeted)
            .dropDestination(for: URL.self) { urls, _ in add(urls); return true } isTargeted: { dropTargeted = $0 }
        }
    }

    private func pageAspect(_ document: PDFDocument) -> CGFloat {
        guard let b = document.page(at: 0)?.bounds(for: .mediaBox), b.height > 0 else { return 0.707 }
        let rotated = (document.page(at: 0)?.rotation ?? 0) % 180 != 0
        return rotated ? b.height / b.width : b.width / b.height
    }

    /// What will happen to a file, in one line on its sheet.
    @ViewBuilder
    private func stampStatus(for file: URL) -> some View {
        switch mode {
        case .pdf:
            if visible {
                SheetStatus(text: tr("layout.sheet.stampPage", stampPage + 1), symbol: "seal")
            } else {
                SheetStatus(text: tr("layout.sheet.noStamp"), symbol: "eye.slash")
            }
        case .batch:
            SheetStatus(text: visible ? tr("sign.batch.stampHint") : tr("layout.sheet.noStamp"), symbol: visible ? "seal" : "eye.slash")
        case .files:
            if files.count > 1 {
                SheetStatus(text: tr("layout.sheet.together"), symbol: "link")
            } else if activeFormat == .cades {
                SheetStatus(text: cadesPackaging == .detached ? tr("layout.sheet.detached", "p7s") : tr("layout.sheet.embedded", "p7m"), symbol: "doc.badge.plus")
            } else {
                SheetStatus(text: packaging == .detached ? tr("layout.sheet.detached", "xml") : tr("layout.sheet.embedded", "xml"), symbol: "doc.badge.plus")
            }
        }
    }

    private func batchResultSheets(_ results: [PDFBatch.Result]) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Verdict(symbol: results.allSatisfy { $0.error == nil } ? "checkmark.seal.fill" : "exclamationmark.triangle.fill",
                    color: results.allSatisfy { $0.error == nil } ? .good : .caution,
                    title: tr("sign.batch.done.title"),
                    detail: tr("sign.batch.done.subtitle", results.filter { $0.error == nil }.count, results.count))
            if let batchNote { Notice(tone: .caution, text: batchNote) }
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 10) {
                    ForEach(results) { r in
                        FileSheet(url: r.output ?? r.input) {
                            if let e = r.error {
                                SheetStatus(text: e, symbol: "xmark.octagon.fill", tone: .danger)
                            } else {
                                SheetStatus(text: tr("sign.done"), symbol: "checkmark.seal.fill", tone: .good)
                            }
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
        }
    }

    // MARK: Inspector

    private var chosen: (token: TokenSnapshot, certificate: TokenCertificate)? {
        let all = model.signingCertificates
        return all.first { $0.certificate.id == selectedCert } ?? all.first
    }

    private var stampContent: StampContent {
        StampContent.make(certificate: chosen?.certificate.certificate, reason: reason, location: location)
    }

    @ViewBuilder
    private var inspector: some View {
        InspectorSection(title: tr("common.certificate")) { certificateArea }
        if files.isEmpty {
            InspectorSection(divider: false) {
                Hint(tr("layout.sign.noFiles"))
            }
        } else {
            InspectorSection(title: tr("sign.format")) {
                if allPDF && files.count > 1 {
                    Picker(tr("layout.sign.batchMode"), selection: $session.combineBatch) {
                        Text(tr("sign.batch.separate")).tag(false)
                        Text(tr("sign.batch.combined")).tag(true)
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                }
                if singlePDF { pdfFormatPicker }
                if mode == .files { fileOptions }
                if mode == .batch { Hint(tr("layout.sign.batchHint")) }
            }
            InspectorSection(title: tr("layout.section.time")) {
                OptionToggle(title: tr("sign.timestamp"), hint: tr("sign.timestamp.hint"), isOn: $session.useTimestamp)
                if useTimestamp, mode != .files {
                    OptionToggle(title: tr("sign.longTerm"), hint: tr("sign.longTerm.hint"), isOn: $session.longTerm)
                }
                if useTimestamp, mode == .files, activeFormat == .xades {
                    OptionToggle(title: tr("sign.complete"), hint: tr("sign.complete.hint"), isOn: $session.completeReferences)
                }
            }
            if mode != .files {
                InspectorSection(title: tr("layout.section.stamp")) {
                    OptionToggle(title: tr("sign.visible"), hint: mode == .batch ? tr("sign.batch.stampHint") : tr("sign.visible.hint"), isOn: $session.visible)
                        .disabled(mode == .pdf && !session.pagesAgree)
                    if mode == .pdf, !session.pagesAgree { Notice(tone: .info, text: tr("stamp.pagesDiffer")) }
                    LabeledField(label: tr("sign.reason"), text: $session.reason)
                    LabeledField(label: tr("sign.location"), text: $session.location)
                }
            }
            InspectorSection(title: tr("sign.algorithm"), divider: error != nil || alreadySigned) { algorithmPicker }
            if alreadySigned { InspectorSection(divider: error != nil) { Notice(tone: .caution, text: tr("sign.alreadySigned")) } }
            if let error { InspectorSection(divider: false) { Notice(tone: .danger, text: error) } }
        }
    }

    private var alreadySigned: Bool {
        guard singlePDF, let mine = chosen?.certificate.certificate else { return false }
        return existingSigners.contains(mine)
    }

    @ViewBuilder
    private var finishedInspector: some View {
        if let chosen {
            InspectorSection(title: tr("common.certificate")) { TokenSummary(token: chosen.token, certificate: chosen.certificate.certificate) }
        }
        InspectorSection(title: tr("layout.sign.saved"), divider: false) {
            if let result {
                LabeledRow(label: tr("layout.file"), value: result.lastPathComponent, labelWidth: 80)
                LabeledRow(label: tr("layout.sign.folder"), value: (result.deletingLastPathComponent().path as NSString).abbreviatingWithTildeInPath, labelWidth: 80, lines: 2)
            } else if let batchResults {
                LabeledRow(label: tr("sign.done"), value: "\(batchResults.filter { $0.error == nil }.count) / \(batchResults.count)", labelWidth: 80)
            }
            if let folder = SignedCopyFolder.current {
                Hint(tr("layout.sign.copyIn", folder.lastPathComponent))
            }
        }
    }

    @ViewBuilder
    private var footer: some View {
        SigningSteps(steps: plannedSteps, current: model.signStep, finished: finished, file: model.signFile, progress: model.signProgress)
        if finished {
            let outputs = result.map { [$0] } ?? (batchResults ?? []).compactMap(\.output)
            PrimaryAction(title: tr("sign.another"), symbol: "plus") { reset() }
            HStack(spacing: 8) {
                SecondaryAction(title: tr("common.reveal")) { NSWorkspace.shared.activateFileViewerSelecting(outputs) }
                    .disabled(outputs.isEmpty)
                if let result {
                    SecondaryAction(title: tr("nav.verify")) { model.verify(result) }
                }
            }
        } else {
            PrimaryAction(title: mode == .batch ? tr("sign.batch.button", files.count) : tr("sign.button"), symbol: "signature", action: sign)
                .disabled(chosen == nil || files.isEmpty || model.pinRequest != nil)
        }
    }

    /// The steps this signature will go through, for the list above the Sign button.
    private var plannedSteps: [SigningStep] {
        var steps: [SigningStep] = [.connecting, .checkingPIN, .signing]
        if useTimestamp { steps.append(.timestamp) }
        if useTimestamp, (mode != .files && longTerm) || (mode == .files && activeFormat == .xades && completeReferences) { steps.append(.longTerm) }
        steps.append(.saving)
        return steps
    }

    private var singlePDF: Bool { files.count == 1 && document != nil }
    private var activeFormat: FileFormat { singlePDF ? pdfFormat : (files.count > 1 ? .xades : fileFormat) }

    private var pdfFormatPicker: some View {
        VStack(alignment: .leading, spacing: 8) {
            Picker(tr("sign.format"), selection: $session.pdfFormat) {
                Text("PAdES").tag(FileFormat.pades)
                Text("XAdES").tag(FileFormat.xades)
                Text("CAdES").tag(FileFormat.cades)
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            Hint(pdfFormat == .pades ? tr("sign.format.pades") : (pdfFormat == .xades ? tr("sign.format.xades") : tr("sign.format.cades")))
        }
    }

    private var algorithmPicker: some View {
        VStack(alignment: .leading, spacing: 6) {
            Picker(tr("sign.algorithm"), selection: Binding(get: { effectiveAlgorithm }, set: { algorithm = $0 })) {
                ForEach(SignatureAlgorithm.available(pss: chosen?.token.supportsPSS ?? false)) { a in
                    Text(a == .standard ? tr("sign.algorithm.recommended", a.name) : a.name).tag(a)
                }
            }
            .pickerStyle(.menu)
            .labelsHidden()
            if effectiveAlgorithm != .standard {
                Hint(tr("sign.algorithm.caution"), tone: .caution)
            }
        }
    }

    @ViewBuilder
    private var certificateArea: some View {
        let certs = model.signingCertificates
        if model.tokens.isEmpty {
            TokenConnectState(compact: true)
        } else if certs.isEmpty {
            Notice(tone: .caution, text: tr("sign.noSigningCert"))
        } else if let chosen {
            TokenSummary(token: chosen.token, certificate: chosen.certificate.certificate)
            if certs.count > 1 {
                Picker(tr("common.certificate"), selection: Binding(get: { chosen.certificate.id }, set: { selectedCert = $0 })) {
                    ForEach(certs, id: \.certificate.id) { c in
                        Text(c.certificate.certificate.displayName).tag(c.certificate.id)
                    }
                }
                .pickerStyle(.menu)
                .labelsHidden()
            }
        }
    }

    private var fileOptions: some View {
        VStack(alignment: .leading, spacing: 10) {
            if !singlePDF {
                Picker(tr("sign.format"), selection: Binding(get: { files.count > 1 ? .xades : fileFormat }, set: { fileFormat = $0 })) {
                    Text("XAdES").tag(FileFormat.xades)
                    Text("CAdES").tag(FileFormat.cades)
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .disabled(files.count > 1)
                Hint(files.count > 1 ? tr("sign.format.multi") : (fileFormat == .xades ? tr("sign.format.xades") : tr("sign.format.cades")))
            }
            Text(tr("sign.packaging")).font(.callout.weight(.medium)).foregroundStyle(Color.ink).padding(.top, 4)
            if activeFormat == .cades {
                Picker(tr("sign.packaging"), selection: $session.cadesPackaging) {
                    Text(tr("sign.detached")).tag(CAdES.Packaging.detached)
                    Text(tr("sign.embedded")).tag(CAdES.Packaging.attached)
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                Hint(cadesPackaging == .detached ? tr("sign.detached.hint") : tr("sign.embedded.hint"))
            } else {
                Picker(tr("sign.packaging"), selection: $session.packaging) {
                    Text(tr("sign.detached")).tag(XAdES.Packaging.detached)
                    Text(tr("sign.embedded")).tag(XAdES.Packaging.embedded)
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                Hint(packaging == .detached ? tr("sign.detached.hint") : tr("sign.embedded.hint"))
                OptionToggle(title: tr("sign.cosign"), isOn: Binding(get: { existingSignature != nil }, set: { on in
                    existingSignature = on ? Panels.open().first : nil
                }))
            }
        }
    }

    private func sign() {
        guard let chosen else { return }
        error = nil
        let inputs = files
        let directory = inputs[0].deletingLastPathComponent()
        let server = useTimestamp ? UserDefaults.standard.timestampServer : nil
        let store = model.trustStore
        let algorithm = effectiveAlgorithm
        let log = model.makeLogger()
        let wantsLongTerm = longTerm
        let wantsComplete = completeReferences
        let report = model.stepReporter()

        if mode == .batch {
            guard let folder = debugSaveTarget.map({ URL(fileURLWithPath: $0, isDirectory: true) }) ?? Panels.open(directories: true, message: tr("sign.batch.folder"), directory: directory).first else { return }
            var options = pdfOptions(single: false)
            options.algorithm = algorithm
            let model = self.model
            let showResults: ([PDFBatch.Result], String?) -> Void = { results, note in
                Task { @MainActor in
                    batchNote = note
                    batchResults = results
                }
            }
            let work: (TokenSigner, String?) throws -> Void = { signer, tsa in
                var o = options
                o.timestampServer = tsa
                o.timestampTrust = store
                o.progress = report
                if tsa != nil, wantsLongTerm { o.longTerm = RevocationCollector(store: store) }
                Task { @MainActor in model.signProgress = 0 }
                defer { Task { @MainActor in model.signProgress = nil } }
                let results = try PDFBatch.sign(inputs: inputs, folder: folder, signer: signer, chain: store.chain(for: signer.certificate), options: o, progress: { done, total in
                    Task { @MainActor in
                        model.signProgress = Double(done) / Double(max(total, 1))
                        model.signFile = (min(done + 1, total), total)
                    }
                })
                for r in results {
                    guard let output = r.output, let data = r.outputData else { continue }
                    log(SignatureRecord(documentName: r.input.lastPathComponent, output: output, outputData: data, format: tsa == nil ? "PAdES" : (PDFVerifier.hasValidationData(data) ? "PAdES-LT" : "PAdES-T"), algorithm: algorithm.name, timestamped: tsa != nil, certificate: signer.certificate))
                }
                showResults(results, SignedCopyFolder.copy(results.compactMap(\.output)))
            }
            model.pinRequest = PINRequest(token: chosen.token, certificate: chosen.certificate, action: { try work($0, server) }, withoutTimestamp: server == nil ? nil : { try work($0, nil) })
            return
        }

        let base = inputs[0].deletingPathExtension().lastPathComponent
        let currentMode = mode
        let format = activeFormat
        let cadesPack = cadesPackaging
        let suggested: String
        switch (currentMode, format) {
        case (.pdf, _): suggested = "\(base)-signed.pdf"
        case (_, .cades): suggested = "\(inputs[0].lastPathComponent).\(cadesPack.fileExtension)"
        default: suggested = existingSignature?.lastPathComponent ?? "\(base)-signature.xml"
        }
        guard let target = debugSaveTarget.map({ URL(fileURLWithPath: $0).appendingPathComponent(suggested) }) ?? Panels.save(suggested: suggested, directory: directory) else { return }
        if inputs.contains(target) {
            error = tr("sign.same")
            return
        }
        let baseOptions = pdfOptions(single: true)
        let pack = packaging
        let existing = existingSignature
        let done: (URL, String?) -> Void = { url, note in
            Task { @MainActor in
                resultNote = note
                result = url
            }
        }
        let work: (TokenSigner, String?) throws -> Void = { signer, tsa in
            let output: Data
            let formatName: String
            var stamper: ((Data) throws -> Data)?
            if let tsa { stamper = { try Timestamp.fetch(digest: HashAlgorithm.sha256.hash($0), server: tsa, trust: store) } }
            var note: String?
            switch (currentMode, format) {
            case (.pdf, _):
                var o = baseOptions
                o.algorithm = algorithm
                o.timestampServer = tsa
                o.timestampTrust = store
                o.progress = report
                if tsa != nil, wantsLongTerm { o.longTerm = RevocationCollector(store: store) }
                output = try PDFSigner.sign(Data(contentsOf: inputs[0]), signer: signer, chain: store.chain(for: signer.certificate), options: o)
                let hasData = PDFVerifier.hasValidationData(output)
                formatName = tsa == nil ? "PAdES" : (hasData ? "PAdES-LT" : "PAdES-T")
                // The signature is good either way, but the person should know it holds less than they asked for.
                if o.longTerm != nil, !hasData { note = tr("sign.longTerm.missing") }
            case (_, .cades):
                output = try CAdES.sign(Data(contentsOf: inputs[0]), packaging: cadesPack, signer: signer, chain: store.chain(for: signer.certificate), algorithm: algorithm, timestamp: stamper, progress: report)
                formatName = tsa == nil ? "CAdES-BES" : "CAdES-T"
            default:
                let parts = try inputs.map { XAdESFile(name: $0.lastPathComponent, data: try Data(contentsOf: $0)) }
                output = try XAdES.sign(files: parts, packaging: pack, signer: signer, existing: try existing.map { try Data(contentsOf: $0) }, algorithm: algorithm, timestamp: stamper,
                                       validation: tsa != nil && wantsComplete ? RevocationCollector(store: store) : nil, progress: report)
                formatName = tsa == nil ? "XAdES-BES" : (wantsComplete ? "XAdES-C" : "XAdES-T")
            }
            report(.saving)
            try output.write(to: target, options: .atomic)
            log(SignatureRecord(documentName: inputs.map(\.lastPathComponent).joined(separator: ", "), output: target, outputData: output, format: formatName, algorithm: algorithm.name, timestamped: tsa != nil, certificate: signer.certificate))
            let notes = [note, SignedCopyFolder.copy([target])].compactMap { $0 }
            done(target, notes.isEmpty ? nil : notes.joined(separator: "\n"))
        }
        model.pinRequest = PINRequest(
            token: chosen.token, certificate: chosen.certificate,
            action: { try work($0, server) },
            withoutTimestamp: server == nil ? nil : { try work($0, nil) })
    }

    /// Development: a folder that stands in for the save panel. Always nil in release builds.
    private var debugSaveTarget: String? {
        #if DEBUG
        ProcessInfo.processInfo.environment["SEMNA_SAVE_TO"]
        #else
        nil
        #endif
    }

    private func pdfOptions(single: Bool) -> PDFSignOptions {
        PDFSignOptions(reason: reason, location: location, rect: visible && single ? stampRect : nil, stamp: visible ? stampContent : nil, pageIndex: visible && single ? stampPage : 0)
    }
}

/// A text field with its label above it, as the inspector lays out fields.
struct LabeledField: View {
    let label: String
    @Binding var text: String
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label).font(.caption).foregroundStyle(Color.wool)
            TextField(label, text: $text).textFieldStyle(.roundedBorder).labelsHidden()
        }
    }
}

/// PDF preview where the signature stamp sits on the page as a live annotation.
struct StampPlacementView: NSViewRepresentable {
    let document: PDFDocument
    let content: StampContent
    let showStamp: Bool
    @Binding var page: Int
    @Binding var rect: CGRect
    /// Read so the view updates, and repaints its cloth, when the appearance changes.
    @Environment(\.colorScheme) private var colorScheme

    func makeNSView(context: Context) -> PlacementPDFView {
        let view = PlacementPDFView()
        // Before the document, which is when PDFKit sets up the area around the pages.
        view.backgroundColor = Self.cloth(NSApp.effectiveAppearance)
        view.displaysPageBreaks = true
        view.pageBreakMargins = NSEdgeInsets(top: 0, left: 0, bottom: 8, right: 0)
        view.displayMode = .singlePageContinuous
        view.document = document
        view.autoScales = true
        view.onMove = { index, r in
            DispatchQueue.main.async {
                page = index
                rect = r
            }
        }
        return view
    }

    /// The inspector's linen, so the page lies on the same cloth as everything else. A fixed colour per
    /// appearance, because PDFView does not resolve dynamic colours for its background.
    static func cloth(_ appearance: NSAppearance) -> NSColor {
        appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
            ? NSColor(srgbRed: 0x1D / 255, green: 0x1B / 255, blue: 0x1B / 255, alpha: 1)
            : NSColor(srgbRed: 0xEA / 255, green: 0xE3 / 255, blue: 0xD6 / 255, alpha: 1)
    }

    func updateNSView(_ view: PlacementPDFView, context: Context) {
        let cloth = Self.cloth(view.effectiveAppearance)
        if view.backgroundColor != cloth { view.backgroundColor = cloth }
        // Recent PDFKit paints its own scroll view, so the cloth goes there too.
        for case let scroll as NSScrollView in view.subviews {
            scroll.backgroundColor = cloth
            scroll.drawsBackground = true
            scroll.contentView.backgroundColor = cloth
            scroll.contentView.drawsBackground = true
            scroll.documentView?.wantsLayer = true
            scroll.documentView?.layer?.backgroundColor = cloth.cgColor
        }
        #if DEBUG
        if ProcessInfo.processInfo.environment["SEMNA_PRINT_PDFVIEW"] != nil {
            func dump(_ v: NSView, _ d: Int) {
                let bg = (v as? NSScrollView)?.backgroundColor.description ?? (v.layer?.backgroundColor.map { "\($0)" } ?? "-")
                fputs(String(repeating: "  ", count: d) + "\(type(of: v)) bg=\(bg)\n", stderr)
                v.subviews.forEach { dump($0, d + 1) }
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) { dump(view, 0) }
        }
        #endif
        view.syncStamp(content: showStamp ? content : nil, page: page, rect: rect)
    }
}

final class StampAnnotation: PDFAnnotation {
    var content: StampContent?
    override func draw(with box: PDFDisplayBox, in context: CGContext) {
        guard let content else { return }
        context.saveGState()
        context.translateBy(x: bounds.minX, y: bounds.minY)
        StampRenderer.draw(content, size: bounds.size, in: context)
        context.restoreGState()
    }
}

final class PlacementPDFView: PDFView {
    var onMove: ((Int, CGRect) -> Void)?
    private var stamp: StampAnnotation?
    private var grabOffset: CGPoint = .zero

    func syncStamp(content: StampContent?, page index: Int, rect: CGRect) {
        guard let document, let page = document.page(at: index) else { return }
        if stamp == nil {
            // The document outlives this view (it is kept while another screen is shown), and so does a stamp an
            // earlier view put on its pages. Only this view's stamp may be on the document.
            for i in 0..<document.pageCount {
                guard let p = document.page(at: i) else { continue }
                for case let old as StampAnnotation in p.annotations { p.removeAnnotation(old) }
            }
        }
        guard let content else {
            if let stamp { stamp.page?.removeAnnotation(stamp); self.stamp = nil }
            return
        }
        if let stamp, stamp.page !== page {
            stamp.page?.removeAnnotation(stamp)
            self.stamp = nil
        }
        if stamp == nil {
            let s = StampAnnotation(bounds: rect, forType: .stamp, withProperties: nil)
            page.addAnnotation(s)
            stamp = s
        }
        if stamp?.content != content { stamp?.content = content; annotationsChanged(on: page) }
        if stamp?.bounds != rect { stamp?.bounds = rect; annotationsChanged(on: page) }
    }

    private func place(with event: NSEvent, center: Bool) {
        guard stamp != nil, let document else { return }
        let local = convert(event.locationInWindow, from: nil)
        guard let page = page(for: local, nearest: true) else { return }
        let p = convert(local, to: page)
        let size = stamp!.bounds.size
        let bounds = page.bounds(for: .mediaBox)
        var origin = center ? CGPoint(x: p.x - size.width / 2, y: p.y - size.height / 2) : CGPoint(x: p.x - grabOffset.x, y: p.y - grabOffset.y)
        origin.x = min(max(origin.x, bounds.minX), bounds.maxX - size.width)
        origin.y = min(max(origin.y, bounds.minY), bounds.maxY - size.height)
        onMove?(document.index(for: page), CGRect(origin: origin, size: size))
    }

    override func mouseDown(with event: NSEvent) {
        guard let stamp, let stampPage = stamp.page else { return super.mouseDown(with: event) }
        let local = convert(event.locationInWindow, from: nil)
        if let page = page(for: local, nearest: true), page === stampPage {
            let p = convert(local, to: page)
            if stamp.bounds.contains(p) {
                grabOffset = CGPoint(x: p.x - stamp.bounds.minX, y: p.y - stamp.bounds.minY)
                return
            }
        }
        grabOffset = CGPoint(x: stamp.bounds.width / 2, y: stamp.bounds.height / 2)
        place(with: event, center: true)
    }

    override func mouseDragged(with event: NSEvent) { place(with: event, center: false) }
    override func mouseUp(with event: NSEvent) {}
}
