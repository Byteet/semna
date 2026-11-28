import SemnaCore
import SwiftUI

struct ProtectView: View {
    enum Mode: Hashable { case encrypt, decrypt }
    enum Method: Hashable { case password, certificate }

    @Environment(AppModel.self) private var model
    @State private var mode: Mode = .encrypt
    @State private var method: Method = .password
    @State private var file: URL?
    @State private var password = ""
    @State private var confirm = ""
    @State private var recipientFile: Certificate?
    @State private var selected: Data?
    @State private var error: String?
    @State private var working = false
    @State private var result: URL?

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
        if let result {
            SuccessPage(title: mode == .encrypt ? tr("protect.done.encrypted") : tr("protect.done.decrypted"), url: result) {
                self.result = nil; file = nil; password = ""; confirm = ""
            }
        } else {
            Page(title: tr("protect.title"), subtitle: tr("protect.subtitle")) {
                Picker("", selection: $mode) {
                    Text(tr("protect.encrypt")).tag(Mode.encrypt)
                    Text(tr("protect.decrypt")).tag(Mode.decrypt)
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .fixedSize()
                .onChange(of: mode) { password = ""; confirm = ""; error = nil }
                if let file {
                    Card {
                        VStack(alignment: .leading, spacing: 18) {
                            HStack {
                                FileChip(url: file)
                                Button(tr("common.chooseAnother")) { self.file = nil }.buttonStyle(.bordered)
                            }
                            Divider()
                            Picker("", selection: $method) {
                                Text(tr("protect.password")).tag(Method.password)
                                Text(tr("protect.certificate")).tag(Method.certificate)
                            }
                            .pickerStyle(.radioGroup)
                            .horizontalRadioGroupLayout()
                            .labelsHidden()
                            if method == .password { passwordFields } else { certificateFields }
                            if let error { Notice(tone: .danger, text: error) }
                            HStack {
                                if working { ProgressView().controlSize(.small) }
                                Spacer()
                                Button(mode == .encrypt ? tr("protect.encrypt") : tr("protect.decrypt"), action: run)
                                    .buttonStyle(.borderedProminent)
                                    .controlSize(.large)
                                    .disabled(!canRun)
                                    .keyboardShortcut(.defaultAction)
                            }
                        }
                    }
                } else {
                    DropZone(symbol: mode == .encrypt ? "lock.doc" : "lock.open", hint: tr("protect.drop.hint")) { file = $0.first }
                }
            }
            .onAppear { if let f = model.takePendingFiles().first { file = f } }
        }
    }

    @ViewBuilder
    private var passwordFields: some View {
        VStack(alignment: .leading, spacing: 10) {
            SecureField(tr("protect.password"), text: $password).textFieldStyle(.roundedBorder).frame(maxWidth: 360)
            if mode == .encrypt {
                SecureField(tr("protect.confirm"), text: $confirm).textFieldStyle(.roundedBorder).frame(maxWidth: 360)
                if !confirm.isEmpty, password != confirm { Notice(tone: .caution, text: tr("protect.mismatch")) }
                Text(tr("protect.warnNoRecovery")).font(.callout).foregroundStyle(.secondary)
            } else {
                Text(tr("protect.warnGarbage")).font(.callout).foregroundStyle(.secondary)
            }
        }
    }

    @ViewBuilder
    private var certificateFields: some View {
        VStack(alignment: .leading, spacing: 10) {
            let all = model.decryptionCertificates
            if mode == .encrypt {
                SectionLabel(text: tr("protect.recipient"))
                if let c = recipientFile {
                    HStack {
                        Text(c.displayName).font(.body.weight(.medium))
                        Button(tr("common.cancel")) { recipientFile = nil }.buttonStyle(.link)
                    }
                }
            }
            if recipientFile == nil, !all.isEmpty {
                Picker("", selection: Binding(get: { tokenChoice?.certificate.id }, set: { selected = $0 })) {
                    ForEach(all, id: \.certificate.id) { c in
                        Text(c.certificate.certificate.displayName).tag(Optional(c.certificate.id))
                    }
                }
                .labelsHidden()
                .frame(maxWidth: 360)
            }
            if mode == .encrypt, recipientFile == nil {
                Button(tr("protect.pickCert"), action: pickCertificate).buttonStyle(.bordered)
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
