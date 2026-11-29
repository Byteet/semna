import SemnaCore
import SwiftUI

/// Verify: the result reads like a verification certificate on paper, a verdict and a timeline of signatures
/// (counter-signatures nested under the one they sign). The inspector shows the selected signature and its actions.
struct VerifyView: View {
    @Environment(AppModel.self) private var model
    /// What this screen is working on. Kept by the model, so it survives switching to another screen and back,
    /// and work that finishes meanwhile (a signature, a check) still lands here.
    @Bindable private var session = AppModel.shared.verifySession
    private var file: URL? { get { session.file } nonmutating set { session.file = newValue } }
    private var reports: [SignatureReport] { get { session.reports } nonmutating set { session.reports = newValue } }
    private var extra: [String: Data] { get { session.extra } nonmutating set { session.extra = newValue } }
    private var error: String? { get { session.error } nonmutating set { session.error = newValue } }
    private var checking: Bool { get { session.checking } nonmutating set { session.checking = newValue } }
    private var carriesContent: Bool { get { session.carriesContent } nonmutating set { session.carriesContent = newValue } }
    private var selected: Int? { get { session.selected } nonmutating set { session.selected = newValue } }
    private var checkedAt: Date { get { session.checkedAt } nonmutating set { session.checkedAt = newValue } }
    @State private var pendingRemoval: SignatureReport?
    @State private var viewing: Certificate?

    private var current: SignatureReport? {
        guard let selected, reports.indices.contains(selected) else { return reports.first }
        return reports[selected]
    }

    var body: some View {
        Workbench {
            canvas
        } inspector: {
            inspector
        } footer: {
            footer
        }
        .onAppear(perform: consumePending)
        .onChange(of: model.pendingFiles) { consumePending() }
        .onChange(of: model.pinRequest == nil) { consumePending() }
        .sheet(item: $viewing) { CertificateSheet(certificate: $0) }
        .confirmationDialog(tr("verify.remove.title"), isPresented: Binding(get: { pendingRemoval != nil }, set: { if !$0 { pendingRemoval = nil } }), titleVisibility: .visible) {
            Button(tr("verify.remove"), role: .destructive) {
                if let report = pendingRemoval { removeSignature(report) }
                pendingRemoval = nil
            }
            Button(tr("common.cancel"), role: .cancel) { pendingRemoval = nil }
        } message: {
            Text(tr("verify.remove.body"))
        }
    }

    // MARK: Canvas

    private var canvas: some View {
        VStack(alignment: .leading, spacing: 18) {
            CanvasHeading(title: tr("verify.title"), subtitle: tr("verify.subtitle")) {
                if file != nil { Button(tr("common.chooseAnother")) { reset() }.glassButtonStyle() }
            }
            if let file {
                ScrollView {
                    certificate(for: file).padding(.bottom, 12)
                }
                .scrollContentBackground(.hidden)
                .dropDestination(for: URL.self) { urls, _ in
                    guard let f = urls.first(where: \.isFileURL) else { return false }
                    open(f)
                    return true
                }
            } else {
                FileDropSurface(title: tr("layout.verify.dropTitle"), message: tr("layout.verify.dropBody")) { urls in
                    if let f = urls.first { open(f) }
                }
            }
        }
        .padding(.horizontal, 28)
        .padding(.top, 22)
        // The certificate scrolls on under the mode bar, so then the canvas keeps no margin at its foot.
        .padding(.bottom, file != nil ? 0 : 20)
    }

    /// The verification certificate: the document, the verdict, then each signature on a stitched timeline.
    private func certificate(for file: URL) -> some View {
        PaperSheet(padding: 28) {
            VStack(alignment: .leading, spacing: 22) {
                HStack(alignment: .center, spacing: 14) {
                    FileThumbnail(url: file, width: 40)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(file.lastPathComponent).font(.body.weight(.medium)).foregroundStyle(Color.ink).lineLimit(1).truncationMode(.middle)
                        Text(tr("layout.verify.checkedAt", Formatters.fileSize(file), Formatters.date(checkedAt, time: true)))
                            .font(.caption).foregroundStyle(Color.wool)
                    }
                    Spacer(minLength: 0)
                }
                if checking {
                    HStack(spacing: 10) {
                        ProgressView().controlSize(.small)
                        Text(tr("layout.verify.checking")).foregroundStyle(Color.wool)
                    }
                } else if let error {
                    Notice(tone: .danger, text: error)
                } else {
                    let o = overall
                    Verdict(symbol: o.symbol, color: o.color, title: o.title, detail: o.detail, size: 24)
                    if !reports.isEmpty {
                        RunningStitchLine(axis: .horizontal, color: .hairline).frame(height: 4)
                        timeline
                        Text(UserDefaults.standard.checkRevocation ? tr("verify.revocation.on") : tr("verify.revocation.off"))
                            .font(.caption).foregroundStyle(Color.wool)
                    }
                }
            }
        }
        .frame(maxWidth: 720, alignment: .leading)
    }

    private var timeline: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(reports.count == 1 ? tr("layout.verify.one") : tr("layout.verify.many", reports.count))
                .font(.subheadline.weight(.semibold)).foregroundStyle(Color.wool).padding(.bottom, 10)
                .accessibilityAddTraits(.isHeader)
            ForEach(Array(reports.enumerated()), id: \.element.id) { i, report in
                TimelineEntry(report: report, info: info(report), number: i + 1, last: i == reports.count - 1,
                              selected: current?.id == report.id) { selected = i }
            }
        }
    }

    // MARK: Verdicts

    struct VerdictInfo {
        let symbol: String
        let color: Color
        let title: String
        let detail: String
    }

    private func missing(_ report: SignatureReport) -> [String] {
        guard case .unreadable = report.integrity else { return [] }
        return report.referencedFiles.filter { extra[$0] == nil }
    }

    private func info(_ report: SignatureReport) -> VerdictInfo {
        switch report.integrity {
        case .altered:
            return VerdictInfo(symbol: "xmark.seal.fill", color: .danger, title: tr("verify.altered"), detail: tr("verify.altered.body"))
        case .unreadable(let why):
            if let name = missing(report).last {
                return VerdictInfo(symbol: "doc.badge.plus", color: .caution, title: tr("verify.needFile"), detail: tr("verify.needFile.body", name))
            }
            return VerdictInfo(symbol: "exclamationmark.triangle.fill", color: .caution, title: tr("verify.unreadable"), detail: why)
        case .intact:
            if case .trusted = report.trust, report.timestampValid != false {
                return VerdictInfo(symbol: "checkmark.seal.fill", color: .good, title: tr("verify.valid"), detail: tr("verify.valid.body"))
            }
            return VerdictInfo(symbol: "exclamationmark.shield.fill", color: .caution, title: tr("verify.untrusted"), detail: tr("verify.untrusted.body"))
        }
    }

    /// The verdict for the whole document: the worst of its signatures.
    private var overall: VerdictInfo {
        if reports.isEmpty {
            return VerdictInfo(symbol: "questionmark.circle", color: .wool, title: tr("verify.none"), detail: tr("verify.none.body"))
        }
        if let changed = reports.first(where: { if case .altered = $0.integrity { return true }; return false }) { return info(changed) }
        if let unreadable = reports.first(where: { if case .unreadable = $0.integrity { return true }; return false }) { return info(unreadable) }
        let infos = reports.map(info)
        if infos.allSatisfy({ $0.color == .good }) {
            return VerdictInfo(symbol: "checkmark.seal.fill", color: .good, title: reports.count == 1 ? tr("verify.valid") : tr("layout.verify.allValid"), detail: tr("verify.valid.body"))
        }
        return infos.first { $0.color != .good } ?? infos[0]
    }

    // MARK: Inspector

    @ViewBuilder
    private var inspector: some View {
        if let report = current, !checking, error == nil {
            let i = info(report)
            InspectorSection(title: tr("layout.selected")) {
                Label { Text(i.title).fontWeight(.medium) } icon: { Image(systemName: i.symbol).foregroundStyle(i.color) }
                if let of = report.counterSignatureOf {
                    Label(tr("verify.counter.of", of + 1), systemImage: "arrow.turn.down.right").font(.callout).foregroundStyle(Color.wool)
                }
                if !missing(report).isEmpty {
                    Button(tr("verify.addFile"), action: addFile)
                }
            }
            if report.signer != nil || report.signedAt != nil {
                InspectorSection(title: tr("layout.verify.details")) {
                    VStack(alignment: .leading, spacing: 7) {
                        if let s = report.signer {
                            LabeledRow(label: tr("verify.signer"), value: s.displayName, labelWidth: 96)
                            if let o = s.subject.organization { LabeledRow(label: tr("cert.organization"), value: o, labelWidth: 96) }
                            LabeledRow(label: tr("cert.issuer"), value: s.issuer.commonName ?? s.issuer.rfc2253, labelWidth: 96)
                        }
                        if let d = report.signedAt { LabeledRow(label: tr("verify.signedAt"), value: Formatters.date(d, time: true), labelWidth: 96) }
                        if let t = report.timestampedAt { LabeledRow(label: tr("verify.timestamp"), value: Formatters.date(t, time: true), labelWidth: 96) }
                        LabeledRow(label: tr("verify.format"), value: report.displayFormat, labelWidth: 96)
                        if let a = report.algorithmName { LabeledRow(label: tr("sign.algorithm"), value: a, labelWidth: 96) }
                        if report.hasValidationData {
                            LabeledRow(label: tr("verify.ltv"), value: tr("verify.ltv.counts", report.validationOCSPs, report.validationCRLs, report.validationCertificates), labelWidth: 96)
                        }
                        if let r = report.reason, !r.isEmpty { LabeledRow(label: tr("verify.reason"), value: r, labelWidth: 96) }
                        if let l = report.location, !l.isEmpty { LabeledRow(label: tr("verify.location"), value: l, labelWidth: 96) }
                        if case .untrusted(let why) = report.trust { LabeledRow(label: tr("verify.trustDetail"), value: why, labelWidth: 96) }
                    }
                    .font(.callout)
                    if report.timestampValid == false { Notice(tone: .danger, text: tr("verify.timestamp.bad")) }
                    if !report.coversWholeFile { Notice(tone: .info, text: tr(report.hasValidationData ? "verify.later.ltv" : "verify.later")) }
                }
            }
            InspectorSection(title: tr("layout.verify.actions"), divider: false) {
                VStack(spacing: 8) {
                    if let signer = report.signer {
                        SecondaryAction(title: tr("verify.viewCertificate"), symbol: "person.text.rectangle") { viewing = signer }
                    }
                    if case .intact = report.integrity, report.signedRevisionLength != nil {
                        SecondaryAction(title: tr("verify.saveRevision"), symbol: "doc.on.doc") { saveRevision(report) }
                    }
                    if case .intact = report.integrity, report.signatureIndex != nil, !model.signingCertificates.isEmpty {
                        SecondaryAction(title: tr("verify.counterSign"), symbol: "signature") { counterSign(report) }
                    }
                    if canRemove(report) {
                        SecondaryAction(title: tr("verify.remove"), symbol: "minus.circle", role: .destructive) { pendingRemoval = report }
                    }
                    if carriesContent {
                        SecondaryAction(title: tr("verify.saveOriginal"), symbol: "doc") { saveOriginal() }
                    }
                }
            }
        } else {
            InspectorSection(title: tr("layout.verify.what"), divider: false) {
                Hint(tr("verify.drop.hint"))
            }
        }
    }

    @ViewBuilder
    private var footer: some View {
        if !reports.isEmpty {
            PrimaryAction(title: tr("verify.report.export"), symbol: "doc.richtext", isDefault: false, action: exportReport)
        } else if let file, !checking, error == nil {
            // Nothing signed it yet: the natural next step is to sign it.
            PrimaryAction(title: tr("layout.verify.signIt"), symbol: "signature") {
                model.section = .sign
                model.pendingFiles = [file]
            }
        } else if file != nil {
            SecondaryAction(title: tr("common.chooseAnother")) { reset() }
        } else {
            PrimaryAction(title: tr("layout.choose")) {
                if let f = Panels.open().first { open(f) }
            }
        }
    }

    /// MoldSign's rules: never the last signature, and never one that someone has counter-signed.
    private func canRemove(_ report: SignatureReport) -> Bool {
        report.signatureIndex != nil && !report.hasCounterSignatures && reports.filter { $0.signatureIndex != nil }.count > 1
    }

    private func removeSignature(_ report: SignatureReport) {
        guard let file, let index = report.signatureIndex else { return }
        let suggested = "\(file.deletingPathExtension().lastPathComponent)-\(tr("verify.remove.filename")).\(file.pathExtension)"
        guard let target = Panels.save(suggested: suggested, directory: file.deletingLastPathComponent()), target != file else { return }
        do {
            try XAdES.removeSignature(try Data(contentsOf: file), index: index).write(to: target, options: .atomic)
            open(target, provided: extra)
        } catch { self.error = error.message }
    }

    /// `provided`: originals the person already added for this signature, kept when the file opened is a new
    /// version of it (after a counter-signature or a removal), so they are not asked for again.
    private func open(_ url: URL, provided: [String: Data] = [:]) {
        reports = []
        extra = provided
        error = nil
        carriesContent = false
        file = url
        check()
    }

    private func counterSign(_ report: SignatureReport) {
        guard let file, let index = report.signatureIndex, let chosen = model.signingCertificates.first else { return }
        let suggested = "\(file.deletingPathExtension().lastPathComponent)-\(tr("verify.counter.filename")).\(file.pathExtension)"
        guard let target = Panels.save(suggested: suggested, directory: file.deletingLastPathComponent()), target != file else { return }
        let store = model.trustStore
        let log = model.makeLogger()
        let provided = extra
        let algorithm = SignatureAlgorithm.available(pss: chosen.token.supportsPSS).contains(model.preferredAlgorithm) ? model.preferredAlgorithm : .standard
        let work: (TokenSigner, String?) throws -> Void = { signer, tsa in
            var stamper: ((Data) throws -> Data)?
            if let tsa { stamper = { try Timestamp.fetch(digest: HashAlgorithm.sha256.hash($0), server: tsa, trust: store) } }
            let output = try XAdES.counterSign(try Data(contentsOf: file), target: index, signer: signer, algorithm: algorithm, timestamp: stamper)
            try output.write(to: target, options: .atomic)
            log(SignatureRecord(documentName: file.lastPathComponent, output: target, outputData: output, format: tsa == nil ? "XAdES counter-signature" : "XAdES-T counter-signature", algorithm: algorithm.name, timestamped: tsa != nil, certificate: signer.certificate))
            Task { @MainActor in open(target, provided: provided) }
        }
        let server = UserDefaults.standard.timestampServer
        model.pinRequest = PINRequest(token: chosen.token, certificate: chosen.certificate, action: { try work($0, server) }, withoutTimestamp: { try work($0, nil) })
    }

    private func consumePending() {
        guard model.pinRequest == nil, let f = model.takePendingFiles().first else { return }
        reset()
        open(f)
    }

    private func reset() { file = nil; reports = []; extra = [:]; error = nil; carriesContent = false; selected = nil; checking = false; session.check = nil }

    private func addFile() {
        for url in Panels.open(multiple: true) {
            if let d = try? Data(contentsOf: url) { extra[url.lastPathComponent] = d }
        }
        check()
    }

    private func check() {
        guard let file else { return }
        checking = true
        error = nil
        let store = model.trustStore
        let revocation = UserDefaults.standard.checkRevocation
        let provided = extra
        let run = UUID()
        session.check = run
        Task {
            let outcome = await Task.detached(priority: .userInitiated) {
                Result { try DocumentVerifier.verify(file: file, provided: provided, trust: store, checkRevocation: revocation) }
            }.value
            // Another file was opened, or this one closed, while it was being checked: its result no longer applies.
            guard session.check == run else { return }
            checking = false
            checkedAt = Date()
            selected = nil
            switch outcome {
            case .success(let r): reports = r.reports; carriesContent = r.carriesContent
            case .failure(let e): reports = []; carriesContent = false; error = e.message
            }
        }
    }

    private func saveRevision(_ report: SignatureReport) {
        guard let file, let length = report.signedRevisionLength else { return }
        let suggested = "\(file.deletingPathExtension().lastPathComponent)-as-signed.pdf"
        guard let target = Panels.save(suggested: suggested, directory: file.deletingLastPathComponent()), target != file else { return }
        do {
            guard let bytes = PDFVerifier.signedRevision(of: try Data(contentsOf: file), length: length) else { return }
            try bytes.write(to: target, options: .atomic)
            NSWorkspace.shared.activateFileViewerSelecting([target])
        } catch { self.error = error.message }
    }

    private func saveOriginal() {
        guard let file else { return }
        guard let target = Panels.save(suggested: file.deletingPathExtension().lastPathComponent, directory: file.deletingLastPathComponent()), target != file else { return }
        do {
            guard let content = try CAdES.extractContent(Data(contentsOf: file)) else { return }
            try content.write(to: target, options: .atomic)
            NSWorkspace.shared.activateFileViewerSelecting([target])
        } catch { self.error = error.message }
    }

    private func exportReport() {
        guard let file else { return }
        guard let target = Panels.save(suggested: "\(file.deletingPathExtension().lastPathComponent)-\(tr("verify.report.filename")).pdf", directory: file.deletingLastPathComponent()) else { return }
        do {
            let data = try Data(contentsOf: file)
            var sections = [VerificationReport.Section(heading: tr("verify.report.file"), rows: [
                (tr("verify.report.name"), file.lastPathComponent),
                ("SHA-256", Formatters.fingerprint(HashAlgorithm.sha256.hash(data))),
                (tr("verify.report.checked"), Formatters.date(Date(), time: true)),
                (tr("verify.report.revocation"), UserDefaults.standard.checkRevocation ? tr("verify.revocation.on") : tr("verify.revocation.off")),
            ])]
            sections += reports.map { r in
                var rows: [(label: String, value: String)] = [(tr("verify.report.detail"), r.verdictDetail)]
                if let s = r.signer {
                    rows.append((tr("verify.signer"), s.displayName))
                    if let o = s.subject.organization { rows.append((tr("cert.organization"), o)) }
                    rows.append((tr("cert.issuer"), s.issuer.commonName ?? s.issuer.rfc2253))
                    rows.append((tr("cert.to"), Formatters.date(s.notAfter)))
                    rows.append((tr("cert.fingerprint"), Formatters.fingerprint(s.sha256)))
                }
                if let d = r.signedAt { rows.append((tr("verify.signedAt"), Formatters.date(d, time: true))) }
                if let t = r.timestampedAt { rows.append((tr("verify.timestamp"), Formatters.date(t, time: true))) }
                rows.append((tr("verify.format"), r.displayFormat))
                if let a = r.algorithmName { rows.append((tr("sign.algorithm"), a)) }
                if case .untrusted(let why) = r.trust { rows.append((tr("verify.trustDetail"), why)) }
                if r.hasValidationData { rows.append((tr("verify.ltv"), tr("verify.ltv.counts", r.validationOCSPs, r.validationCRLs, r.validationCertificates))) }
                if let of = r.counterSignatureOf { rows.append((tr("verify.counter"), tr("verify.counter.of", of + 1))) }
                if !r.coversWholeFile { rows.append((tr("verify.report.note"), tr(r.hasValidationData ? "verify.later.ltv" : "verify.later"))) }
                return VerificationReport.Section(heading: r.verdictTitle, rows: rows)
            }
            try VerificationReport.pdf(title: tr("verify.report.title"), sections: sections, footer: tr("verify.report.footer")).write(to: target, options: .atomic)
            NSWorkspace.shared.activateFileViewerSelecting([target])
        } catch { self.error = error.message }
    }
}


extension SignatureReport {
    var displayFormat: String {
        guard format == "ETSI.CAdES.detached" else { return format }
        if timestampedAt == nil { return "PAdES" }
        return hasValidationData ? "PAdES-LT" : "PAdES-T"
    }

    var verdictTitle: String {
        switch integrity {
        case .altered: return tr("verify.altered")
        case .unreadable: return tr("verify.unreadable")
        case .intact:
            if case .trusted = trust, timestampValid != false { return tr("verify.valid") }
            return tr("verify.untrusted")
        }
    }

    var verdictDetail: String {
        switch integrity {
        case .altered: return tr("verify.altered.body")
        case .unreadable(let why): return why
        case .intact:
            if case .trusted = trust, timestampValid != false { return tr("verify.valid.body") }
            return tr("verify.untrusted.body")
        }
    }
}


/// One signature on the certificate's timeline: a marker on a running stitch, the signer, when, and how.
private struct TimelineEntry: View {
    let report: SignatureReport
    let info: VerifyView.VerdictInfo
    let number: Int
    let last: Bool
    let selected: Bool
    let onSelect: () -> Void

    private var nested: Bool { report.counterSignatureOf != nil }

    var body: some View {
        Button(action: onSelect) {
            HStack(alignment: .top, spacing: 12) {
                VStack(spacing: 0) {
                    ZStack {
                        Circle().fill(Color.panel).frame(width: 26, height: 26)
                        Circle().strokeBorder(info.color, lineWidth: 1.5).frame(width: 26, height: 26)
                        Image(systemName: info.symbol).font(.system(size: 12, weight: .semibold)).foregroundStyle(info.color)
                    }
                    if !last {
                        RunningStitchLine(color: .hairline).frame(width: 26).frame(minHeight: 22, maxHeight: .infinity)
                    }
                }
                VStack(alignment: .leading, spacing: 4) {
                    if let of = report.counterSignatureOf {
                        Label(tr("verify.counter.of", of + 1), systemImage: "arrow.turn.down.right").font(.caption).foregroundStyle(Color.wool)
                    }
                    Text(report.signer?.displayName ?? tr("layout.verify.unknownSigner"))
                        .font(.system(size: 17, weight: .medium, design: .serif)).foregroundStyle(Color.ink)
                    HStack(spacing: 8) {
                        FormatChip(text: report.displayFormat)
                        Text(info.title).font(.caption.weight(.medium)).foregroundStyle(info.color)
                    }
                    if let d = report.timestampedAt ?? report.signedAt {
                        Text(tr(report.timestampedAt != nil ? "layout.verify.timestamped" : "layout.verify.signed", Formatters.date(d, time: true)))
                            .font(.caption).foregroundStyle(Color.wool)
                    }
                    if let o = report.signer?.subject.organization {
                        Text(o).font(.caption).foregroundStyle(Color.wool).lineLimit(1)
                    }
                }
                .padding(.bottom, last ? 0 : 16)
                Spacer(minLength: 0)
            }
            .padding(.vertical, 6)
            .padding(.horizontal, 8)
            .background(selected ? Color.stitch.opacity(0.07) : .clear, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(.leading, nested ? 34 : 0)
        .accessibilityLabel(tr("layout.verify.entry.a11y", number, report.signer?.displayName ?? tr("layout.verify.unknownSigner"), info.title))
        .accessibilityAddTraits(selected ? [.isSelected] : [])
    }
}
