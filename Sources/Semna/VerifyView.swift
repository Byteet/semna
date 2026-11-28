import SemnaCore
import SwiftUI

struct VerifyView: View {
    @Environment(AppModel.self) private var model
    @State private var file: URL?
    @State private var reports: [SignatureReport] = []
    @State private var extra: [String: Data] = [:]
    @State private var error: String?
    @State private var checking = false
    @State private var carriesContent = false
    @State private var pendingRemoval: SignatureReport?
    @State private var viewing: Certificate?

    var body: some View {
        Page(title: tr("verify.title"), subtitle: tr("verify.subtitle")) {
            if let file {
                HStack {
                    FileChip(url: file)
                    if !reports.isEmpty { Button(tr("verify.report.export"), action: exportReport).buttonStyle(.bordered) }
                    if carriesContent { Button(tr("verify.saveOriginal"), action: saveOriginal).buttonStyle(.bordered) }
                    Button(tr("common.chooseAnother")) { reset() }.buttonStyle(.bordered)
                }
                if checking { ProgressView().controlSize(.small) }
                if let error { Notice(tone: .danger, text: error) }
                if !checking, error == nil, reports.isEmpty {
                    Verdict(symbol: "questionmark.circle", color: .secondary, title: tr("verify.none"), detail: tr("verify.none.body"))
                }
                ForEach(reports) { report in
                    ReportCard(report: report, multiple: reports.count > 1, addFile: addFile, hasFile: { extra[$0] != nil }, saveRevision: saveRevision,
                               viewCertificate: { viewing = $0 },
                               counterSign: report.signatureIndex == nil || model.signingCertificates.isEmpty ? nil : { counterSign(report) },
                               remove: canRemove(report) ? { pendingRemoval = report } : nil)
                }
                if !reports.isEmpty {
                    Text(UserDefaults.standard.checkRevocation ? tr("verify.revocation.on") : tr("verify.revocation.off"))
                        .font(.callout).foregroundStyle(.secondary)
                }
            } else {
                DropZone(symbol: "checkmark.seal", hint: tr("verify.drop.hint")) { urls in
                    file = urls.first
                    check()
                }
            }
        }
        .onAppear(perform: consumePending)
        .onChange(of: model.pendingFiles) { consumePending() }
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
            open(target)
        } catch { self.error = error.message }
    }

    private func open(_ url: URL) {
        reports = []
        file = url
        check()
    }

    private func counterSign(_ report: SignatureReport) {
        guard let file, let index = report.signatureIndex, let chosen = model.signingCertificates.first else { return }
        let suggested = "\(file.deletingPathExtension().lastPathComponent)-\(tr("verify.counter.filename")).\(file.pathExtension)"
        guard let target = Panels.save(suggested: suggested, directory: file.deletingLastPathComponent()), target != file else { return }
        let store = model.trustStore
        let log = model.makeLogger()
        let algorithm = SignatureAlgorithm.available(pss: chosen.token.supportsPSS).contains(model.preferredAlgorithm) ? model.preferredAlgorithm : .standard
        let work: (TokenSigner, String?) throws -> Void = { signer, tsa in
            var stamper: ((Data) throws -> Data)?
            if let tsa { stamper = { try Timestamp.fetch(digest: HashAlgorithm.sha256.hash($0), server: tsa, trust: store) } }
            let output = try XAdES.counterSign(try Data(contentsOf: file), target: index, signer: signer, algorithm: algorithm, timestamp: stamper)
            try output.write(to: target, options: .atomic)
            log(SignatureRecord(documentName: file.lastPathComponent, output: target, outputData: output, format: tsa == nil ? "XAdES counter-signature" : "XAdES-T counter-signature", algorithm: algorithm.name, timestamped: tsa != nil, certificate: signer.certificate))
            Task { @MainActor in open(target) }
        }
        let server = UserDefaults.standard.timestampServer
        model.pinRequest = PINRequest(token: chosen.token, certificate: chosen.certificate, action: { try work($0, server) }, withoutTimestamp: { try work($0, nil) })
    }

    private func consumePending() {
        guard let f = model.takePendingFiles().first else { return }
        reset()
        file = f
        check()
    }

    private func reset() { file = nil; reports = []; extra = [:]; error = nil; carriesContent = false }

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
        var provided = extra
        Task {
            let outcome = await Task.detached(priority: .userInitiated) { () -> Result<(reports: [SignatureReport], carries: Bool), Error> in
                Result {
                    let data = try Data(contentsOf: file)
                    if data.prefix(1024).range(of: Data("%PDF-".utf8)) != nil {
                        return (try PDFVerifier.verify(data, trust: store, checkRevocation: revocation), false)
                    }
                    if CAdES.looksLikeSignature(data) {
                        let detached = try CAdES.isDetached(data)
                        // A detached .p7s usually sits beside the file it covers, under the same name.
                        let name = file.deletingPathExtension().lastPathComponent
                        var content = provided[name]
                        if detached, content == nil { content = try? Data(contentsOf: file.deletingPathExtension()) }
                        return (try CAdES.verify(data, detachedContent: content, contentName: name, trust: store, checkRevocation: revocation), !detached)
                    }
                    for name in (try? XAdES.externalFiles(in: data)) ?? [] where provided[name] == nil {
                        let sibling = file.deletingLastPathComponent().appendingPathComponent(name)
                        if let d = try? Data(contentsOf: sibling) { provided[name] = d }
                    }
                    return (try XAdES.verify(data, files: provided, trust: store, checkRevocation: revocation), false)
                }
            }.value
            checking = false
            switch outcome {
            case .success(let r): reports = r.reports; carriesContent = r.carries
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

struct Verdict: View {
    let symbol: String
    let color: Color
    let title: String
    let detail: String
    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: symbol).font(.system(size: 30)).foregroundStyle(color)
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.system(size: 20, weight: .medium, design: .serif))
                Text(detail).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
    }
}

struct ReportCard: View {
    let report: SignatureReport
    let multiple: Bool
    let addFile: () -> Void
    let hasFile: (String) -> Bool
    let saveRevision: (SignatureReport) -> Void
    var viewCertificate: ((Certificate) -> Void)? = nil
    var counterSign: (() -> Void)? = nil
    var remove: (() -> Void)? = nil

    private var missing: [String] {
        guard case .unreadable = report.integrity else { return [] }
        return report.referencedFiles.filter { !hasFile($0) }
    }

    @ViewBuilder
    private var verdict: some View {
        switch report.integrity {
        case .altered:
            Verdict(symbol: "xmark.seal.fill", color: .danger, title: tr("verify.altered"), detail: tr("verify.altered.body"))
        case .unreadable(let why):
            if let name = missing.last {
                Verdict(symbol: "doc.badge.plus", color: .caution, title: tr("verify.needFile"), detail: tr("verify.needFile.body", name))
            } else {
                Verdict(symbol: "exclamationmark.triangle.fill", color: .caution, title: tr("verify.unreadable"), detail: why)
            }
        case .intact:
            if case .trusted = report.trust, report.timestampValid != false {
                Verdict(symbol: "checkmark.seal.fill", color: .good, title: tr("verify.valid"), detail: tr("verify.valid.body"))
            } else {
                Verdict(symbol: "exclamationmark.shield.fill", color: .caution, title: tr("verify.untrusted"), detail: tr("verify.untrusted.body"))
            }
        }
    }

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: 16) {
                if let of = report.counterSignatureOf {
                    Label(tr("verify.counter.of", of + 1), systemImage: "arrow.turn.down.right").font(.callout.weight(.medium)).foregroundStyle(.secondary)
                }
                verdict
                if !missing.isEmpty {
                    Button(tr("verify.addFile"), action: addFile).buttonStyle(.bordered)
                }
                if report.signer != nil {
                    Divider()
                    VStack(alignment: .leading, spacing: 8) {
                        if let s = report.signer {
                            LabeledRow(label: tr("verify.signer"), value: s.displayName)
                            if let o = s.subject.organization { LabeledRow(label: tr("cert.organization"), value: o) }
                            LabeledRow(label: tr("cert.issuer"), value: s.issuer.commonName ?? s.issuer.rfc2253)
                        }
                        if let d = report.signedAt { LabeledRow(label: tr("verify.signedAt"), value: Formatters.date(d, time: true)) }
                        if let t = report.timestampedAt { LabeledRow(label: tr("verify.timestamp"), value: Formatters.date(t, time: true)) }
                        LabeledRow(label: tr("verify.format"), value: report.displayFormat)
                        if let a = report.algorithmName { LabeledRow(label: tr("sign.algorithm"), value: a) }
                        if report.hasValidationData {
                            LabeledRow(label: tr("verify.ltv"), value: tr("verify.ltv.counts", report.validationOCSPs, report.validationCRLs, report.validationCertificates))
                        }
                        if let r = report.reason, !r.isEmpty { LabeledRow(label: tr("verify.reason"), value: r) }
                        if let l = report.location, !l.isEmpty { LabeledRow(label: tr("verify.location"), value: l) }
                        if case .untrusted(let why) = report.trust { LabeledRow(label: tr("verify.trustDetail"), value: why) }
                    }
                }
                if report.timestampValid == false { Notice(tone: .danger, text: tr("verify.timestamp.bad")) }
                if !report.coversWholeFile { Notice(tone: .info, text: tr(report.hasValidationData ? "verify.later.ltv" : "verify.later")) }
                HStack(spacing: 8) {
                    if let signer = report.signer, let viewCertificate {
                        Button(tr("verify.viewCertificate")) { viewCertificate(signer) }
                    }
                    if case .intact = report.integrity, report.signedRevisionLength != nil {
                        Button(tr("verify.saveRevision")) { saveRevision(report) }
                    }
                    if case .intact = report.integrity, let counterSign {
                        Button(tr("verify.counterSign"), action: counterSign)
                    }
                    if let remove {
                        Button(tr("verify.remove"), role: .destructive, action: remove)
                    }
                }
                .buttonStyle(.bordered)
            }
        }
    }
}
