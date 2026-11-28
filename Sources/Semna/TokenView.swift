import SemnaCore
import SwiftUI

struct TokenView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.openSettings) private var openSettings
    @State private var detail: Certificate?
    @State private var pinMode: PINChangeSheet.Mode?
    @State private var pinDone: String?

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
        Card(padding: 44) {
            VStack(spacing: 16) {
                Image(systemName: "key.card")
                    .font(.system(size: 44, weight: .light))
                    .foregroundStyle(Color.ink)
                Text(tr("token.empty.title")).font(.system(size: 22, weight: .medium, design: .serif))
                Text(tr("token.empty.body")).foregroundStyle(.secondary).multilineTextAlignment(.center).frame(maxWidth: 380)
                Button(tr("token.empty.check")) { openSettings() }.buttonStyle(.bordered)
            }
            .frame(maxWidth: .infinity)
        }
    }

    @ViewBuilder
    private func connected(_ token: TokenSnapshot) -> some View {
        let primary = token.certificates.first(where: { !$0.certificate.keyUsage.contains(.keyCertSign) })?.certificate
        HeroCard(token: token, certificate: primary)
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
                        CertificateRow(certificate: c.certificate) { detail = c.certificate }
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

/// The token rendered as a physical credential. The one expressive surface in the app.
struct HeroCard: View {
    let token: TokenSnapshot
    let certificate: Certificate?

    private var progress: Double {
        guard let c = certificate else { return 0 }
        let total = c.notAfter.timeIntervalSince(c.notBefore)
        return total > 0 ? min(max(Date().timeIntervalSince(c.notBefore) / total, 0), 1) : 1
    }

    var body: some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(LinearGradient(colors: [Color(red: 0.20, green: 0.23, blue: 0.62), Color(red: 0.075, green: 0.086, blue: 0.27)],
                                     startPoint: .topLeading, endPoint: .bottomTrailing))
            Canvas { ctx, s in
                let side = s.height * 1.15
                let r = CGRect(x: s.width - side * 0.72, y: -side * 0.08, width: side, height: side)
                ctx.fill(Path(BrandMark.ring(in: r)), with: .color(.white.opacity(0.05)))
            }
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Image(systemName: "cpu").font(.system(size: 26, weight: .light)).foregroundStyle(Color(red: 0.95, green: 0.80, blue: 0.55))
                    Spacer()
                    Text(token.label).font(.callout.weight(.medium)).foregroundStyle(.white.opacity(0.75)).lineLimit(1)
                }
                Spacer(minLength: 22)
                Text(certificate?.displayName ?? token.label)
                    .font(.system(size: 30, weight: .medium, design: .serif))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                if let org = certificate?.subject.organization {
                    Text(org).foregroundStyle(.white.opacity(0.72)).lineLimit(1).padding(.top, 2)
                }
                Spacer(minLength: 22)
                if let c = certificate {
                    HStack(alignment: .lastTextBaseline) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(tr("token.validUntil")).font(.caption).foregroundStyle(.white.opacity(0.6))
                            Text(Formatters.date(c.notAfter)).foregroundStyle(.white)
                        }
                        Spacer()
                        Text(c.isExpired ? tr("token.expired") : tr("token.daysLeft", c.daysUntilExpiry()))
                            .font(.callout.weight(.medium))
                            .foregroundStyle(c.isExpired || c.daysUntilExpiry() <= 60 ? Color(red: 1, green: 0.62, blue: 0.5) : .white.opacity(0.85))
                    }
                    GeometryReader { g in
                        ZStack(alignment: .leading) {
                            Capsule().fill(.white.opacity(0.16))
                            Capsule().fill(.white.opacity(0.85)).frame(width: g.size.width * progress)
                        }
                    }
                    .frame(height: 4)
                    .padding(.top, 10)
                }
            }
            .padding(26)
        }
        .frame(maxWidth: 560, minHeight: 250)
        .shadow(color: Color(red: 0.08, green: 0.09, blue: 0.3).opacity(0.28), radius: 18, y: 10)
    }
}

struct CertificateRow: View {
    let certificate: Certificate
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
