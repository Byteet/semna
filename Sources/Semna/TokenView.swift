import SemnaCore
import SwiftUI

struct TokenView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.openSettings) private var openSettings
    @State private var detail: Certificate?
    @State private var pinMode: PINChangeSheet.Mode?
    @State private var pinDone: String?
    /// The certificate on the card, when the token holds several that can sign. nil means the first.
    @State private var shown: Data?

    var body: some View {
        Page(title: tr("token.title"), subtitle: tr("token.subtitle")) {
            if let token = model.token {
                connected(token)
            } else {
                empty
            }
        }
        .sheet(item: $detail) { CertificateSheet(certificate: $0) }
        #if DEBUG
        .onAppear { if ProcessInfo.processInfo.environment["SEMNA_SHOW"] == "changepin" { pinMode = .change } }
        #endif
        .sheet(item: $pinMode) { mode in
            if let token = model.token {
                PINChangeSheet(mode: mode, token: token) {
                    pinDone = mode == .change ? tr("pin.changed") : (mode == .unblock ? tr("pin.unblocked") : tr("puk.changed"))
                }
            }
        }
    }

    private var empty: some View {
        TokenCardPlaceholder {
            VStack(spacing: 16) {
                TokenGlyph()
                    .stroke(Color.ink, style: StrokeStyle(lineWidth: 1.6, lineJoin: .round))
                    .frame(width: 52, height: 52)
                    .accessibilityHidden(true)
                Text(tr("token.empty.title")).font(.system(size: 22, weight: .medium, design: .serif))
                Text(tr("token.empty.body")).foregroundStyle(.secondary).multilineTextAlignment(.center).frame(maxWidth: 380)
                Button(tr("token.empty.check")) { openSettings() }.buttonStyle(.bordered)
            }
        }
    }

    @ViewBuilder
    private func connected(_ token: TokenSnapshot) -> some View {
        let personal = token.certificates.map(\.certificate).filter { !$0.keyUsage.contains(.keyCertSign) }
        let primary = personal.first { $0.der == shown } ?? personal.first
        TokenCard(token: token, certificate: primary)
        #if DEBUG
        let _ = { if let i = ProcessInfo.processInfo.environment["SEMNA_CARD_INDEX"].flatMap(Int.init), shown == nil, i < personal.count {
            DispatchQueue.main.async { shown = personal[i].der } } }()
        #endif
        if personal.count > 1 {
            CertificateChooser(certificates: personal, selection: Binding(get: { primary?.der }, set: { shown = $0 }))
        }
        if token.pukLocked {
            Notice(tone: .danger, text: tr("token.pukLocked"))
        } else if token.pinLocked {
            Notice(tone: .danger, text: tr("token.locked"))
        }
        if let primary {
            if primary.isExpired {
                Notice(tone: .danger, text: tr("token.expiredBanner"))
            } else if primary.daysUntilExpiry() <= 60 {
                HStack {
                    Notice(tone: .caution, text: tr("token.expiring", primary.daysUntilExpiry()))
                    Link(tr("token.contact"), destination: URL(string: "mailto:pki@stisc.gov.md")!)
                }
            }
        }
        if let pinDone { Notice(tone: .good, text: pinDone) }
        HStack(spacing: 10) {
            Button(tr("token.changePIN")) { pinDone = nil; pinMode = .change }.disabled(token.pinLocked)
            Button(tr("token.unblock")) { pinDone = nil; pinMode = .unblock }.disabled(token.pukLocked)
            Button(tr("token.changePUK")) { pinDone = nil; pinMode = .changePUK }.disabled(token.pukLocked)
            Spacer()
        }
        .controlSize(.large)
        .buttonStyle(.bordered)
        TokenDetails(token: token)
        SectionLabel(text: tr("token.certificates"))
        if token.certificates.isEmpty {
            Card { Text(tr("token.nocerts")).foregroundStyle(.secondary) }
        } else {
            Card(padding: 0) {
                VStack(spacing: 0) {
                    ForEach(Array(token.certificates.enumerated()), id: \.element.id) { i, c in
                        if i > 0 { Divider().padding(.leading, 56) }
                        CertificateRow(certificate: c.certificate, onCard: personal.count > 1 && c.certificate == primary) { detail = c.certificate }
                    }
                }
            }
        }
    }
}

extension PINChangeSheet.Mode: Identifiable {
    var id: Int {
        switch self {
        case .change: 0
        case .unblock: 1
        case .changePUK: 2
        }
    }
}

/// What the token reports about itself.
struct TokenDetails: View {
    let token: TokenSnapshot

    private var pinStatus: String {
        if token.pinLocked { return tr("token.status.locked") }
        if token.pinFinalTry { return tr("token.status.final") }
        if token.pinCountLow { return tr("token.status.low") }
        return tr("token.status.ok")
    }
    private var pukStatus: String {
        if token.pukLocked { return tr("token.status.locked") }
        if token.pukFinalTry { return tr("token.status.final") }
        if token.pukCountLow { return tr("token.status.low") }
        return tr("token.status.ok")
    }
    private func size(_ bytes: Int) -> String { ByteCountFormatter.string(fromByteCount: Int64(bytes), countStyle: .memory) }

    var body: some View {
        DisclosureGroup(tr("token.info")) {
            VStack(alignment: .leading, spacing: 8) {
                LabeledRow(label: tr("token.details.pin"), value: pinStatus)
                LabeledRow(label: "PUK", value: pukStatus)
                LabeledRow(label: tr("token.details.model"), value: [token.manufacturer, token.model].filter { !$0.isEmpty }.joined(separator: ", "))
                LabeledRow(label: tr("token.details.serial"), value: token.serial, mono: true)
                LabeledRow(label: tr("token.details.versions"), value: tr("token.details.versions.value", token.hardwareVersion, token.firmwareVersion))
                if let total = token.totalMemory, let free = token.freeMemory {
                    LabeledRow(label: tr("token.details.memory"), value: tr("token.details.memory.value", size(free), size(total)))
                }
                LabeledRow(label: tr("token.details.reader"), value: token.reader)
                LabeledRow(label: tr("token.details.driver"), value: token.driver, mono: true)
            }
            .padding(.top, 8)
        }
    }
}

struct CertificateRow: View {
    let certificate: Certificate
    var onCard = false
    let onOpen: () -> Void
    var body: some View {
        Button(action: onOpen) {
            HStack(spacing: 14) {
                Image(systemName: certificate.keyUsage.contains(.keyCertSign) ? "building.columns" : "person.text.rectangle")
                    .font(.title2.weight(.light)).foregroundStyle(Color.ink).frame(width: 28)
                VStack(alignment: .leading, spacing: 2) {
                    Text(certificate.displayName).font(.body.weight(.medium))
                    Text(certificate.issuer.commonName ?? certificate.issuer.rfc2253).font(.callout).foregroundStyle(.secondary).lineLimit(1)
                }
                Spacer()
                if onCard {
                    Text(tr("card.shown")).font(.caption.weight(.medium)).foregroundStyle(.primary)
                        .padding(.horizontal, 8).padding(.vertical, 3)
                        .background(Color.inkFill.opacity(0.10), in: Capsule())
                }
                Text(usage).font(.callout).foregroundStyle(.secondary)
                Image(systemName: "chevron.right").font(.caption.weight(.semibold)).foregroundStyle(.tertiary)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
    private var usage: String {
        var parts: [String] = []
        if certificate.canSign { parts.append(tr("cert.usage.sign")) }
        if certificate.canDecrypt { parts.append(tr("cert.usage.decrypt")) }
        return parts.joined(separator: ", ")
    }
}

struct CertificateSheet: View {
    @State var certificate: Certificate
    @Environment(\.dismiss) private var dismiss
    @Environment(AppModel.self) private var model

    /// From the root down to the certificate, the way certification paths are usually read.
    private var path: [Certificate] { model.trustStore.path(for: certificate).reversed() }
    private var pathTrusted: Bool {
        if case .trusted = model.trustStore.evaluate(certificate, at: min(Date(), certificate.notAfter.addingTimeInterval(-60))) { return true }
        return false
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(certificate.displayName).font(.system(size: 22, weight: .medium, design: .serif))
            VStack(alignment: .leading, spacing: 10) {
                LabeledRow(label: tr("cert.holder"), value: certificate.displayName)
                if let o = certificate.subject.organization { LabeledRow(label: tr("cert.organization"), value: o) }
                if let s = certificate.subject.serialNumber { LabeledRow(label: tr("cert.idno"), value: s) }
                LabeledRow(label: tr("cert.issuer"), value: certificate.issuer.commonName ?? certificate.issuer.rfc2253)
                LabeledRow(label: tr("cert.from"), value: Formatters.date(certificate.notBefore))
                LabeledRow(label: tr("cert.to"), value: Formatters.date(certificate.notAfter))
                LabeledRow(label: tr("cert.key"), value: certificate.isRSA ? "RSA \(certificate.keyBits)" : "EC")
                LabeledRow(label: tr("cert.serial"), value: certificate.serialHex, mono: true)
                LabeledRow(label: tr("cert.fingerprint"), value: Formatters.fingerprint(certificate.sha256), mono: true)
            }
            Divider()
            VStack(alignment: .leading, spacing: 6) {
                SectionLabel(text: tr("cert.path"))
                ForEach(Array(path.enumerated()), id: \.element.id) { depth, c in
                    Button {
                        certificate = c
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: depth == 0 ? "building.columns" : "arrow.turn.down.right").foregroundStyle(.secondary)
                            Text(c.displayName).fontWeight(c == certificate ? .semibold : .regular).lineLimit(1)
                        }
                        .padding(.leading, CGFloat(depth) * 14)
                    }
                    .buttonStyle(.plain)
                }
                Label(pathTrusted ? tr("cert.path.trusted") : tr("cert.path.untrusted"), systemImage: pathTrusted ? "checkmark.seal.fill" : "exclamationmark.triangle.fill")
                    .font(.callout).foregroundStyle(pathTrusted ? Color.good : Color.caution)
            }
            HStack {
                Button(tr("token.export")) {
                    if let url = Panels.save(suggested: "\(certificate.displayName).cer", directory: nil) {
                        try? certificate.der.write(to: url, options: .atomic)
                    }
                }
                Spacer()
                Button(tr("common.done")) { dismiss() }.keyboardShortcut(.defaultAction).buttonStyle(.borderedProminent)
            }
        }
        .padding(24)
        .frame(width: 600)
    }
}
