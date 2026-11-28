import PDFKit
import SemnaCore
import SwiftUI

struct SignView: View {
    enum Mode { case pdf, batch, files }
    enum FileFormat: Hashable { case pades, xades, cades }

    @Environment(AppModel.self) private var model
    @State private var files: [URL] = []
    @State private var document: PDFDocument?
    @State private var result: URL?
    @State private var batchResults: [PDFBatch.Result]?
    @State private var batchNote: String?
    @State private var error: String?

    @State private var selectedCert: Data?
    @State private var algorithm: SignatureAlgorithm?
    @State private var useTimestamp = true
    /// Keeps a PDF signature checkable after the certificate services are gone. MoldSign always adds this.
    @State private var longTerm = true
    @State private var completeReferences = false
    @State private var resultNote: String?
    @State private var visible = true
    @State private var reason = UserDefaults.standard.string(forKey: "defaultReason") ?? tr("stamp.reason.default")
    @State private var location = UserDefaults.standard.string(forKey: "defaultLocation") ?? "Moldova"
    @State private var fileFormat: FileFormat = .xades
    /// A PDF defaults to a signature inside the PDF, and can use a separate signature file instead.
    @State private var pdfFormat: FileFormat = .pades
    @State private var combineBatch = false
    @State private var packaging: XAdES.Packaging = .detached
    @State private var cadesPackaging: CAdES.Packaging = .detached
    @State private var existingSignature: URL?
    @State private var stampPage = 0
    @State private var stampRect: CGRect = .zero
    /// Certificates that have already signed the open PDF.
    @State private var existingSigners: [Certificate] = []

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

    var body: some View {
        Group {
            if let batchResults {
                BatchResultsPage(results: batchResults, note: batchNote) { reset() }
            } else if let result {
                SuccessPage(title: tr("sign.done"), url: result, note: resultNote) { reset() }
            } else if files.isEmpty {
                Page(title: tr("sign.title"), subtitle: tr("sign.subtitle")) {
                    DropZone(symbol: "signature", hint: tr("sign.drop.hint"), allowsMultiple: true, onFiles: load)
                    if let error { Notice(tone: .danger, text: error) }
                }
            } else {
                HStack(spacing: 0) {
                    preview
                    Divider()
                    inspector.frame(width: 340)
                }
                .background(Color.canvas)
            }
        }
        .onAppear(perform: consumePending)
        .onChange(of: model.pendingFiles) { consumePending() }
        .onChange(of: Lang.current) {
            // The built-in reason follows the language. Anything the user typed is left alone.
            if Strings.table["stamp.reason.default"]?.contains(reason) == true { reason = tr("stamp.reason.default") }
        }
        .onChange(of: model.signingCertificates.map(\.certificate.id)) { _, ids in
            if let s = selectedCert, !ids.contains(s) { selectedCert = nil }
        }
    }

    private func consumePending() {
        let urls = model.takePendingFiles()
        if !urls.isEmpty { reset(); load(urls) }
        #if DEBUG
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
            existingSigners = (try? Data(contentsOf: urls[0])).map(PDFVerifier.existingSigners) ?? []
            if let page = d.page(at: 0) {
                let b = page.bounds(for: .mediaBox)
                stampRect = CGRect(x: b.maxX - PDFSigner.stampSize.width - 36, y: b.minY + 36, width: PDFSigner.stampSize.width, height: PDFSigner.stampSize.height)
            }
        } else {
            document = nil
        }
        files = urls
    }

    @ViewBuilder
    private var preview: some View {
        if let document, mode == .pdf {
            StampPlacementView(document: document, content: stampContent, showStamp: visible, page: $stampPage, rect: $stampRect)
                .ignoresSafeArea(edges: .top)
        } else {
            Page(title: tr("sign.files"), subtitle: mode == .batch ? tr("sign.batch.subtitle", files.count) : tr("sign.files.subtitle")) {
                Card(padding: 0) {
                    VStack(spacing: 0) {
                        ForEach(files, id: \.self) { f in
                            FileChip(url: f) {
                                files.removeAll { $0 == f }
                                if files.isEmpty { reset() } else if files.count == 1 { load(files) }
                            }
                            .padding(12)
                            Divider()
                        }
                        Button(tr("sign.addFiles")) {
                            let more = Panels.open(multiple: true).filter { !files.contains($0) }
                            files.append(contentsOf: more)
                            if document != nil, !more.isEmpty { document = nil }
                        }
                        .buttonStyle(.link)
                        .padding(12)
                    }
                }
            }
        }
    }

    private var chosen: (token: TokenSnapshot, certificate: TokenCertificate)? {
        let all = model.signingCertificates
        return all.first { $0.certificate.id == selectedCert } ?? all.first
    }

    private var stampContent: StampContent {
        StampContent.make(certificate: chosen?.certificate.certificate, reason: reason, location: location)
    }

    private var inspector: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                if mode == .pdf, let f = files.first { FileChip(url: f) }
                VStack(alignment: .leading, spacing: 8) {
                    SectionLabel(text: tr("common.certificate"))
                    certificatePicker
                }
                Divider()
                if allPDF && files.count > 1 {
                    Picker("", selection: $combineBatch) {
                        Text(tr("sign.batch.separate")).tag(false)
                        Text(tr("sign.batch.combined")).tag(true)
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                }
                if singlePDF, let mine = chosen?.certificate.certificate, existingSigners.contains(mine) {
                    Notice(tone: .caution, text: tr("sign.alreadySigned"))
                }
                if singlePDF { pdfFormatPicker }
                if mode == .files { fileOptions } else { pdfOptions }
                algorithmPicker
                Toggle(isOn: $useTimestamp) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(tr("sign.timestamp"))
                        Text(tr("sign.timestamp.hint")).font(.caption).foregroundStyle(.secondary)
                    }
                }
                if useTimestamp, mode != .files {
                    Toggle(isOn: $longTerm) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(tr("sign.longTerm"))
                            Text(tr("sign.longTerm.hint")).font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
                if useTimestamp, mode == .files, activeFormat == .xades {
                    Toggle(isOn: $completeReferences) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(tr("sign.complete"))
                            Text(tr("sign.complete.hint")).font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
                if let error { Notice(tone: .danger, text: error) }
                HStack {
                    Button(tr("common.chooseAnother")) { reset() }.buttonStyle(.bordered)
                    Spacer()
                    Button(action: sign) {
                        Label(mode == .batch ? tr("sign.batch.button", files.count) : tr("sign.button"), systemImage: "signature").padding(.horizontal, 6)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    .disabled(chosen == nil)
                    .keyboardShortcut(.defaultAction)
                }
            }
            .padding(20)
        }
        .background(Color.panel)
    }

    private var singlePDF: Bool { files.count == 1 && document != nil }
    private var activeFormat: FileFormat { singlePDF ? pdfFormat : (files.count > 1 ? .xades : fileFormat) }

    private var pdfFormatPicker: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionLabel(text: tr("sign.format"))
            Picker("", selection: $pdfFormat) {
                Text("PAdES").tag(FileFormat.pades)
                Text("XAdES").tag(FileFormat.xades)
                Text("CAdES").tag(FileFormat.cades)
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            Text(pdfFormat == .pades ? tr("sign.format.pades") : (pdfFormat == .xades ? tr("sign.format.xades") : tr("sign.format.cades")))
                .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        }
    }

    private var algorithmPicker: some View {
        VStack(alignment: .leading, spacing: 6) {
            SectionLabel(text: tr("sign.algorithm"))
            Picker("", selection: Binding(get: { effectiveAlgorithm }, set: { algorithm = $0 })) {
                ForEach(SignatureAlgorithm.available(pss: chosen?.token.supportsPSS ?? false)) { a in
                    Text(a == .standard ? tr("sign.algorithm.recommended", a.name) : a.name).tag(a)
                }
            }
            .labelsHidden()
            if effectiveAlgorithm != .standard {
                Text(tr("sign.algorithm.caution")).font(.caption).foregroundStyle(Color.caution).fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    @ViewBuilder
    private var certificatePicker: some View {
        let certs = model.signingCertificates
        if model.tokens.isEmpty {
            Notice(tone: .info, text: tr("sign.needToken"))
        } else if certs.isEmpty {
            Notice(tone: .caution, text: tr("sign.noSigningCert"))
        } else if certs.count == 1, let only = certs.first {
            VStack(alignment: .leading, spacing: 2) {
                Text(only.certificate.certificate.displayName).font(.body.weight(.medium))
                Text(only.certificate.certificate.issuer.commonName ?? "").font(.caption).foregroundStyle(.secondary)
            }
        } else {
            Picker("", selection: Binding(get: { chosen?.certificate.id }, set: { selectedCert = $0 })) {
                ForEach(certs, id: \.certificate.id) { c in
                    Text(c.certificate.certificate.displayName).tag(Optional(c.certificate.id))
                }
            }
            .labelsHidden()
        }
    }

    private var pdfOptions: some View {
        VStack(alignment: .leading, spacing: 12) {
            Toggle(isOn: $visible) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(tr("sign.visible"))
                    Text(mode == .batch ? tr("sign.batch.stampHint") : tr("sign.visible.hint")).font(.caption).foregroundStyle(.secondary)
                }
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(tr("sign.reason")).font(.caption).foregroundStyle(.secondary)
                TextField("", text: $reason).textFieldStyle(.roundedBorder)
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(tr("sign.location")).font(.caption).foregroundStyle(.secondary)
                TextField("", text: $location).textFieldStyle(.roundedBorder)
            }
        }
    }

    private var fileOptions: some View {
        VStack(alignment: .leading, spacing: 12) {
            if !singlePDF {
                SectionLabel(text: tr("sign.format"))
                Picker("", selection: Binding(get: { files.count > 1 ? .xades : fileFormat }, set: { fileFormat = $0 })) {
                    Text("XAdES").tag(FileFormat.xades)
                    Text("CAdES").tag(FileFormat.cades)
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .disabled(files.count > 1)
                Text(files.count > 1 ? tr("sign.format.multi") : (fileFormat == .xades ? tr("sign.format.xades") : tr("sign.format.cades")))
                    .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
            SectionLabel(text: tr("sign.packaging"))
            if activeFormat == .cades {
                Picker("", selection: $cadesPackaging) {
                    Text(tr("sign.detached")).tag(CAdES.Packaging.detached)
                    Text(tr("sign.embedded")).tag(CAdES.Packaging.attached)
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                Text(cadesPackaging == .detached ? tr("sign.detached.hint") : tr("sign.embedded.hint")).font(.caption).foregroundStyle(.secondary)
            } else {
                Picker("", selection: $packaging) {
                    Text(tr("sign.detached")).tag(XAdES.Packaging.detached)
                    Text(tr("sign.embedded")).tag(XAdES.Packaging.embedded)
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                Text(packaging == .detached ? tr("sign.detached.hint") : tr("sign.embedded.hint")).font(.caption).foregroundStyle(.secondary)
                Toggle(tr("sign.cosign"), isOn: Binding(get: { existingSignature != nil }, set: { on in
                    existingSignature = on ? Panels.open().first : nil
                }))
                if let existingSignature { FileChip(url: existingSignature) }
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

struct BatchResultsPage: View {
    let results: [PDFBatch.Result]
    var note: String? = nil
    let onAnother: () -> Void
    private var signed: Int { results.filter { $0.error == nil }.count }
    var body: some View {
        Page(title: tr("sign.batch.done.title"), subtitle: tr("sign.batch.done.subtitle", signed, results.count)) {
            if let note { Notice(tone: .caution, text: note) }
            Card(padding: 0) {
                VStack(spacing: 0) {
                    ForEach(results) { r in
                        HStack(alignment: .firstTextBaseline, spacing: 10) {
                            Image(systemName: r.error == nil ? "checkmark.circle.fill" : "xmark.octagon.fill")
                                .foregroundStyle(r.error == nil ? Color.good : Color.danger)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(r.input.lastPathComponent).lineLimit(1).truncationMode(.middle)
                                Text(r.output?.lastPathComponent ?? r.error ?? "").font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                            }
                            Spacer()
                        }
                        .padding(12)
                        Divider()
                    }
                }
            }
            HStack {
                if let first = results.first(where: { $0.output != nil })?.output {
                    Button(tr("common.reveal")) { NSWorkspace.shared.activateFileViewerSelecting(results.compactMap(\.output).isEmpty ? [first] : results.compactMap(\.output)) }
                }
                Button(tr("sign.another"), action: onAnother).buttonStyle(.borderedProminent)
            }
            .controlSize(.large)
        }
    }
}

struct SuccessPage: View {
    let title: String
    let url: URL
    var note: String? = nil
    let onAnother: () -> Void
    var body: some View {
        VStack(spacing: 18) {
            SemnaMark(size: 72)
            Text(title).font(.system(size: 30, weight: .medium, design: .serif))
            Text(tr("sign.savedAs", url.lastPathComponent)).foregroundStyle(.secondary)
            if let note { Notice(tone: .caution, text: note).frame(maxWidth: 480) }
            HStack {
                Button(tr("common.reveal")) { NSWorkspace.shared.activateFileViewerSelecting([url]) }
                Button(tr("sign.another"), action: onAnother).buttonStyle(.borderedProminent)
            }
            .controlSize(.large)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.canvas)
    }
}

/// PDF preview where the signature stamp sits on the page as a live annotation.
struct StampPlacementView: NSViewRepresentable {
    let document: PDFDocument
    let content: StampContent
    let showStamp: Bool
    @Binding var page: Int
    @Binding var rect: CGRect

    func makeNSView(context: Context) -> PlacementPDFView {
        let view = PlacementPDFView()
        view.document = document
        view.autoScales = true
        view.displayMode = .singlePageContinuous
        view.displaysPageBreaks = true
        view.backgroundColor = NSColor(name: nil) { a in
            a.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? NSColor(white: 0.1, alpha: 1) : NSColor(white: 0.9, alpha: 1)
        }
        view.onMove = { index, r in
            DispatchQueue.main.async {
                page = index
                rect = r
            }
        }
        return view
    }

    func updateNSView(_ view: PlacementPDFView, context: Context) {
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
