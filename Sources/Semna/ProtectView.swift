import SemnaCore
import SwiftUI

struct ProtectView: View {
    enum Mode: Hashable { case encrypt, decrypt }
    enum Method: Hashable { case password, certificate }

    @Environment(AppModel.self) private var model
    /// What this screen is working on. Kept by the model, so it survives switching to another screen and back,
    /// and work that finishes meanwhile (a signature, a check) still lands here.
    @Bindable private var session = AppModel.shared.protectSession
    private var mode: ProtectView.Mode { get { session.mode } nonmutating set { session.mode = newValue } }
    private var method: ProtectView.Method { get { session.method } nonmutating set { session.method = newValue } }
    private var file: URL? { get { session.file } nonmutating set { session.file = newValue } }
    private var recipientFile: Certificate? { get { session.recipientFile } nonmutating set { session.recipientFile = newValue } }
    private var selected: Data? { get { session.selected } nonmutating set { session.selected = newValue } }
    private var error: String? { get { session.error } nonmutating set { session.error = newValue } }
    private var working: Bool { get { session.working } nonmutating set { session.working = newValue } }
    private var result: URL? { get { session.result } nonmutating set { session.result = newValue } }
    @State private var password = ""
    @State private var confirm = ""

    private var tokenChoice: (token: TokenSnapshot, certificate: TokenCertificate)? {
        let all = model.decryptionCertificates
        return all.first { $0.certificate.id == selected } ?? all.first
    }
    private var recipient: Certificate? { recipientFile ?? tokenChoice?.certificate.certificate }

    private var canRun: Bool {
        guard file != nil, !working else { return false }
        switch (mode, method) {
        case (.encrypt, .password): return !password.isEmpty && password == confirm
        case (.decrypt, .password): return !password.isEmpty
        case (.encrypt, .certificate): return recipient != nil
        case (.decrypt, .certificate): return tokenChoice != nil
        }
    }

    var body: some View {
        Workbench {
            canvas
        } inspector: {
            inspector
        } footer: {
            footer
        }
        .onAppear { if let f = model.takePendingFiles().first { file = f } }
    }

    private func startOver() { result = nil; file = nil; password = ""; confirm = ""; error = nil }

    private var canvas: some View {
        VStack(alignment: .leading, spacing: 18) {
            CanvasHeading(title: tr("protect.title"), subtitle: tr("protect.subtitle")) {
                Picker(tr("protect.title"), selection: $session.mode) {
                    Text(tr("protect.encrypt")).tag(Mode.encrypt)
                    Text(tr("protect.decrypt")).tag(Mode.decrypt)
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .fixedSize()
                .disabled(result != nil || working)
                .onChange(of: mode) { password = ""; confirm = ""; error = nil }
            }
            if let result {
                Verdict(symbol: "checkmark.seal.fill", color: .good, title: mode == .encrypt ? tr("protect.done.encrypted") : tr("protect.done.decrypted"), detail: tr("sign.savedAs", result.lastPathComponent))
                FileSheet(url: result) {
                    SheetStatus(text: mode == .encrypt ? tr("layout.protect.locked") : tr("layout.protect.opened"), symbol: mode == .encrypt ? "lock.fill" : "lock.open.fill", tone: .good)
                }
                Spacer(minLength: 0)
            } else if let file {
                FileSheet(url: file, onRemove: working ? nil : { self.file = nil }) {
                    SheetStatus(text: mode == .encrypt ? tr("layout.protect.willLock") : tr("layout.protect.willOpen"), symbol: mode == .encrypt ? "lock" : "lock.open")
                }
                Spacer(minLength: 0)
            } else {
                FileDropSurface(title: mode == .encrypt ? tr("layout.protect.dropEncrypt") : tr("layout.protect.dropDecrypt"),
                                message: mode == .encrypt ? tr("layout.protect.dropEncrypt.body") : tr("layout.protect.dropDecrypt.body")) { file = $0.first }
            }
        }
        .padding(.horizontal, 28)
        .padding(.top, 22)
        .padding(.bottom, 20)
    }

    @ViewBuilder
    private var inspector: some View {
        if let result {
            InspectorSection(title: tr("layout.sign.saved"), divider: false) {
                LabeledRow(label: tr("layout.file"), value: result.lastPathComponent, labelWidth: 80)
                LabeledRow(label: tr("layout.sign.folder"), value: (result.deletingLastPathComponent().path as NSString).abbreviatingWithTildeInPath, labelWidth: 80, lines: 2)
            }
        } else {
            InspectorSection(title: tr("layout.protect.method")) {
                Picker(tr("layout.protect.method"), selection: $session.method) {
                    Text(tr("protect.password")).tag(Method.password)
                    Text(tr("protect.certificate")).tag(Method.certificate)
                }
                .pickerStyle(.segmented)
                .labelsHidden()
            }
            InspectorSection(title: method == .password ? tr("protect.password") : (mode == .encrypt ? tr("protect.recipient") : tr("common.certificate")), divider: error != nil) {
                if method == .password { passwordFields } else { certificateFields }
            }
            if let error { InspectorSection(divider: false) { Notice(tone: .danger, text: error) } }
        }
    }

    @ViewBuilder
    private var footer: some View {
        if let result {
            PrimaryAction(title: tr("layout.protect.another"), symbol: "plus") { startOver() }
            SecondaryAction(title: tr("common.reveal")) { NSWorkspace.shared.activateFileViewerSelecting([result]) }
        } else {
            if working {
                HStack(spacing: 8) { ProgressView().controlSize(.small); Text(tr("layout.working")).foregroundStyle(Color.wool) }
            }
            PrimaryAction(title: mode == .encrypt ? tr("protect.encrypt") : tr("protect.decrypt"), symbol: mode == .encrypt ? "lock.fill" : "lock.open.fill", action: run)
                .disabled(!canRun)
        }
    }

    @ViewBuilder
    private var passwordFields: some View {
        VStack(alignment: .leading, spacing: 10) {
            SecureField(tr("protect.password"), text: $password).textFieldStyle(.roundedBorder)
            if mode == .encrypt {
                SecureField(tr("protect.confirm"), text: $confirm).textFieldStyle(.roundedBorder)
                if !confirm.isEmpty, password != confirm { Notice(tone: .caution, text: tr("protect.mismatch")) }
                Hint(tr("protect.warnNoRecovery"))
            } else {
                Hint(tr("protect.warnGarbage"))
            }
        }
    }

    @ViewBuilder
    private var certificateFields: some View {
        VStack(alignment: .leading, spacing: 10) {
            let all = model.decryptionCertificates
            if mode == .encrypt {
                if let c = recipientFile {
                    HStack {
                        Text(c.displayName).font(.body.weight(.medium))
                        Button(tr("common.cancel")) { recipientFile = nil }.buttonStyle(.inlineLink)
                    }
                }
            }
            if recipientFile == nil, !all.isEmpty {
                Picker("", selection: Binding(get: { tokenChoice?.certificate.id }, set: { selected = $0 })) {
                    ForEach(all, id: \.certificate.id) { c in
                        Text(c.certificate.certificate.displayName).tag(Optional(c.certificate.id))
                    }
                }
                .pickerStyle(.menu)
                .labelsHidden()
            }
            if mode == .encrypt, recipientFile == nil {
                Button(tr("protect.pickCert"), action: pickCertificate).glassButtonStyle()
            }
            if mode == .decrypt, all.isEmpty { Notice(tone: .info, text: tr("sign.needToken")) }
            if mode == .encrypt, recipient == nil { Notice(tone: .info, text: tr("protect.noCert")) }
        }
    }

    private func pickCertificate() {
        guard let url = Panels.open().first, let data = try? Data(contentsOf: url) else { return }
        do {
            recipientFile = try Self.parseCertificate(data)
            error = nil
        } catch {
            self.error = error.message
        }
    }

    private static func parseCertificate(_ data: Data) throws -> Certificate {
        if let text = String(data: data, encoding: .utf8), text.contains("BEGIN CERTIFICATE") {
            let body = text.components(separatedBy: "\n").filter { !$0.hasPrefix("-----") }.joined()
            if let der = Data(base64Encoded: body.trimmingCharacters(in: .whitespacesAndNewlines)) { return try Certificate(der: der) }
        }
        return try Certificate(der: data)
    }

    private func run() {
        guard let file else { return }
        error = nil
        let isEncrypt = mode == .encrypt
        let suggested = isEncrypt
            ? file.lastPathComponent + (method == .password ? ".symmetric.p7m" : ".p7m")
            : strippedName(file)
        guard let target = Panels.save(suggested: suggested, directory: file.deletingLastPathComponent()) else { return }
        guard target != file else { error = tr("sign.same"); return }
        let done: @Sendable (URL) -> Void = { url in Task { @MainActor in result = url } }

        if !isEncrypt, method == .certificate, let choice = tokenChoice {
            model.pinRequest = PINRequest(token: choice.token, certificate: choice.certificate) { signer in
                let plain = try CMS.openEnvelope(Data(contentsOf: file), signer: signer)
                try plain.write(to: target, options: .atomic)
                done(target)
            }
            return
        }
        working = true
        let secret = password, method = self.method, who = recipient
        password = ""; confirm = ""
        Task {
            let outcome = await Task.detached(priority: .userInitiated) { () -> Result<Void, Error> in
                Result {
                    let data = try Data(contentsOf: file)
                    let output: Data
                    switch (isEncrypt, method) {
                    case (true, .password): output = try PasswordCrypto.encrypt(data, password: secret)
                    case (false, .password): output = try PasswordCrypto.decrypt(data, password: secret)
                    case (true, .certificate):
                        guard let who else { throw SemnaError.keyNotFound }
                        output = try CMS.envelop(data, recipient: who)
                    case (false, .certificate): throw SemnaError.keyNotFound
                    }
                    try output.write(to: target, options: .atomic)
                }
            }.value
            working = false
            switch outcome {
            case .success: result = target
            case .failure(let e): error = e.message
            }
        }
    }

    private func strippedName(_ url: URL) -> String {
        var name = url.lastPathComponent
        for suffix in [".symmetric.p7m", ".p7m"] where name.hasSuffix(suffix) {
            name.removeLast(suffix.count)
            return name
        }
        return "decrypted-\(name)"
    }
}
