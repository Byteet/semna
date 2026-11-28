import SemnaCore
import SwiftUI

/// The token, as it appears all over the window: the chip in the toolbar, the panel it opens, the compact summary
/// at the top of the Sign inspector, and the friendly state shown while no token is connected.
enum TokenPresentation {
    /// The certificates of the person on the token (not the issuing authorities).
    static func personal(_ token: TokenSnapshot) -> [Certificate] {
        token.certificates.map(\.certificate).filter { !$0.keyUsage.contains(.keyCertSign) }
    }

    /// A name short enough for the toolbar: the whole name when it fits, else the first name and an initial.
    /// Names written in capitals, as on many certificates, are shown in normal case.
    static func shortName(_ name: String) -> String {
        var n = name.trimmingCharacters(in: .whitespaces)
        if n == n.uppercased(), n != n.lowercased() { n = n.capitalized(with: Lang.current.locale) }
        guard n.count > 18 else { return n }
        let words = n.split(separator: " ")
        guard words.count > 1, let initial = words[1].first else { return String(n.prefix(17)) + "…" }
        return "\(words[0]) \(initial)."
    }

    enum State { case none, ready, expiring, problem }
    static func state(_ token: TokenSnapshot?, _ certificate: Certificate?) -> State {
        guard let token else { return .none }
        if token.pinLocked || certificate?.isExpired == true { return .problem }
        if let c = certificate, c.daysUntilExpiry() < 30 { return .expiring }
        return .ready
    }
    static func color(_ state: State) -> Color {
        switch state {
        case .none: .wool
        case .ready: .good
        case .expiring: .caution
        case .problem: .danger
        }
    }
    static func statusText(_ token: TokenSnapshot?, _ certificate: Certificate?) -> String {
        guard let token else { return tr("status.none") }
        if token.pinLocked { return tr("status.locked") }
        if certificate?.isExpired == true { return tr("token.expired") }
        return tr("status.connected")
    }
}

/// Opens Settings on the Drivers tab, where a missing token is usually explained.
struct CheckDriversButton: View {
    var style: Style = .bordered
    enum Style { case bordered, link }
    @Environment(\.openSettings) private var openSettings
    @Environment(AppModel.self) private var model
    var body: some View {
        let button = Button(tr("token.empty.check")) {
            model.tokenPanelOpen = false
            UserDefaults.standard.set(SettingsTab.drivers.rawValue, forKey: SettingsTab.key)
            openSettings()
        }
        switch style {
        case .bordered: button.buttonStyle(.bordered)
        case .link: button.buttonStyle(.inlineLink)
        }
    }
}

/// The token chip in the toolbar: the token glyph, a short name and a status dot. Opens the token panel.
struct TokenChip: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let token = model.token
        let certificate = token.flatMap { TokenPresentation.personal($0).first }
        let state = TokenPresentation.state(token, certificate)
        let name = certificate.map { TokenPresentation.shortName($0.displayName) } ?? token?.label ?? tr("status.none")
        Button {
            model.tokenPanelOpen.toggle()
        } label: {
            HStack(spacing: 7) {
                TokenGlyph()
                    .stroke(state == .none ? Color.wool : Color.ink, style: StrokeStyle(lineWidth: 1.3, lineJoin: .round))
                    .frame(width: 17, height: 17)
                Text(name)
                    .font(.callout.weight(.medium))
                    .foregroundStyle(state == .none ? Color.wool : Color.ink)
                    .lineLimit(1)
                StatusDot(state: state)
            }
            .padding(.horizontal, 10)
            .frame(height: 26)
            .modifier(ChipBackground())
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .help(tr("layout.token.help"))
        .accessibilityLabel(tr("layout.token.a11y", name, TokenPresentation.statusText(token, certificate)))
        .accessibilityAddTraits(model.tokenPanelOpen ? .isSelected : [])
    }
}

/// From macOS 26 the toolbar draws its own glass around each item, so the chip only draws a capsule before that.
private struct ChipBackground: ViewModifier {
    func body(content: Content) -> some View {
        if #available(macOS 26, *) {
            content
        } else {
            content
                .background(Color.panel, in: Capsule())
                .overlay(Capsule().strokeBorder(Color.hairline))
        }
    }
}

/// A status dot. Hollow when nothing is connected, so the state never depends on colour alone (the chip also
/// says it in words, and VoiceOver reads them).
struct StatusDot: View {
    let state: TokenPresentation.State
    var body: some View {
        let color = TokenPresentation.color(state)
        Group {
            if state == .none {
                Circle().strokeBorder(color, lineWidth: 1.5)
            } else {
                Circle().fill(color)
            }
        }
        .frame(width: 8, height: 8)
        .accessibilityHidden(true)
    }
}

/// The token panel slides over from the right edge of the window, above a light scrim. A drawer rather than a
/// popover: toolbar items can be hosted more than once, which makes a popover anchored to one unreliable.
struct TokenDrawer: ViewModifier {
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content.overlay {
            ZStack(alignment: .trailing) {
                if model.tokenPanelOpen {
                    Color.black.opacity(0.16)
                        .contentShape(Rectangle())
                        .onTapGesture { model.tokenPanelOpen = false }
                        .transition(.opacity)
                        .accessibilityHidden(true)
                    VStack(spacing: 0) {
                        HStack(alignment: .firstTextBaseline) {
                            HStack(alignment: .firstTextBaseline, spacing: 10) {
                                StitchRhombus(cell: 3.6).alignmentGuide(.firstTextBaseline) { $0.height / 2 + 7 }
                                Text(tr("token.title")).font(.system(size: 21, weight: .medium, design: .serif)).foregroundStyle(Color.ink)
                                    .accessibilityAddTraits(.isHeader)
                            }
                            Spacer()
                            Button(tr("layout.close")) { model.tokenPanelOpen = false }
                                .glassButtonStyle()
                                .keyboardShortcut(.cancelAction)
                        }
                        .padding(.horizontal, 20)
                        .padding(.top, 18)
                        .padding(.bottom, 4)
                        TokenPanel()
                    }
                    .frame(width: 460)
                    .frame(maxHeight: .infinity)
                    // A floating panel inset from the window edge. Solid linen, not glass: it holds content (the card,
                    // the rows), which must stay legible over whatever is behind it. Its controls are glass.
                    .background(Color.canvas, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(Color.hairline))
                    .shadow(color: Brand.cardShadow.opacity(0.22), radius: 24, y: 8)
                    .padding(10)
                    .transition(reduceMotion ? .opacity : .move(edge: .trailing).combined(with: .opacity))
                    .accessibilityElement(children: .contain)
                    .accessibilityAddTraits(.isModal)
                    .accessibilityLabel(tr("token.title"))
                }
            }
            .animation(reduceMotion ? .easeOut(duration: 0.12) : .snappy(duration: 0.25), value: model.tokenPanelOpen)
        }
    }
}

/// The token panel: the token card, the certificate it shows, the PIN and PUK actions, the saved PIN and the
/// device details. Opened from the toolbar chip.
struct TokenPanel: View {
    @Environment(AppModel.self) private var model
    /// The certificate on the card, when the token holds several that can sign. nil means the first.
    @State private var shown: Data?
    @State private var savedRevision = 0

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if let token = model.token {
                    connected(token)
                } else {
                    TokenConnectState()
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 14)
        }
        .scrollContentBackground(.hidden)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        #if DEBUG
        .onAppear {
            if ProcessInfo.processInfo.environment["SEMNA_SHOW"] == "changepin" { model.presentTokenSheet(.pin(.change)) }
            if let i = ProcessInfo.processInfo.environment["SEMNA_CARD_INDEX"].flatMap(Int.init), let t = model.token {
                let personal = TokenPresentation.personal(t)
                if i < personal.count { shown = personal[i].der }
            }
        }
        #endif
    }

    @ViewBuilder
    private func connected(_ token: TokenSnapshot) -> some View {
        let personal = TokenPresentation.personal(token)
        let primary = personal.first { $0.der == shown } ?? personal.first
        TokenCard(token: token, certificate: primary)
        if personal.count > 1 {
            Picker(tr("card.choose"), selection: Binding(get: { primary?.der }, set: { shown = $0 })) {
                ForEach(personal, id: \.id) { c in
                    Text("\(c.displayName), \(c.notAfter.formatted(Date.FormatStyle(date: .numeric, time: .omitted).locale(Lang.current.locale)))").tag(Optional(c.der))
                }
            }
            .pickerStyle(.menu)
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
                Notice(tone: .caution, text: tr("token.expiring", primary.daysUntilExpiry()))
                Link(tr("token.contact"), destination: URL(string: "mailto:pki@stisc.gov.md")!).font(.callout)
            }
        }
        if let done = model.tokenMessage { Notice(tone: .good, text: done) }

        PanelGroup(title: tr("layout.token.pin")) {
            PanelRow(symbol: "key", title: tr("token.changePIN")) { model.tokenMessage = nil; model.presentTokenSheet(.pin(.change)) }
                .disabled(token.pinLocked)
            PanelRow(symbol: "lock.open", title: tr("token.unblock")) { model.tokenMessage = nil; model.presentTokenSheet(.pin(.unblock)) }
                .disabled(token.pukLocked)
            PanelRow(symbol: "key.horizontal", title: tr("token.changePUK")) { model.tokenMessage = nil; model.presentTokenSheet(.pin(.changePUK)) }
                .disabled(token.pukLocked)
            savedPIN(token, primary)
        }

        PanelGroup(title: tr("token.certificates")) {
            if token.certificates.isEmpty {
                Text(tr("token.nocerts")).foregroundStyle(Color.wool).padding(12)
            } else {
                ForEach(token.certificates, id: \.id) { c in
                    CertificateRow(certificate: c.certificate, onCard: personal.count > 1 && c.certificate == primary) {
                        model.presentTokenSheet(.certificate(c.certificate))
                    }
                }
            }
        }
        TokenDetails(token: token)
    }

    /// Whether a PIN is kept in the Keychain for the certificate on the card, and a way to forget it.
    @ViewBuilder
    private func savedPIN(_ token: TokenSnapshot, _ certificate: Certificate?) -> some View {
        let entry = token.certificates.first { $0.certificate == certificate }
        let _ = savedRevision
        if let entry, SavedPIN.canRemember(token) {
            let saved = SavedPIN.isSaved(token, entry)
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Image(systemName: "touchid").foregroundStyle(saved ? Color.good : Color.wool).frame(width: 20).accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(saved ? tr("layout.token.saved") : tr("layout.token.notSaved"))
                    Text(saved ? tr("layout.token.saved.hint") : tr("layout.token.notSaved.hint")).font(.caption).foregroundStyle(Color.wool).fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 6)
                if saved {
                    Button(tr("savedPins.delete"), role: .destructive) {
                        SavedPIN.store.delete(SavedPIN.key(token, entry))
                        savedRevision += 1
                    }
                    .controlSize(.small)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
        }
    }
}

/// A group of rows on a paper card inside the token panel.
private struct PanelGroup<Content: View>: View {
    let title: String
    @ViewBuilder var content: Content
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.subheadline.weight(.semibold)).foregroundStyle(Color.wool).accessibilityAddTraits(.isHeader)
            VStack(alignment: .leading, spacing: 0) {
                Group { content }
            }
            .background(Color.panel, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(Color.hairline))
        }
    }
}

/// An action row in the token panel.
private struct PanelRow: View {
    let symbol: String
    let title: String
    let action: () -> Void
    @Environment(\.isEnabled) private var enabled
    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: symbol).frame(width: 20).foregroundStyle(Color.ink).accessibilityHidden(true)
                Text(title).foregroundStyle(enabled ? Color.ink : Color.wool)
                Spacer()
                Image(systemName: "chevron.right").font(.caption.weight(.semibold)).foregroundStyle(Color.wool).accessibilityHidden(true)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .overlay(alignment: .bottom) { Rectangle().fill(Color.hairline).frame(height: 1).padding(.leading, 42) }
    }
}

/// Shown wherever a token is needed and none is connected: what to do, and where to look when it does not work.
struct TokenConnectState: View {
    var compact = false
    var body: some View {
        VStack(alignment: .leading, spacing: compact ? 8 : 12) {
            HStack(alignment: .center, spacing: 12) {
                TokenGlyph()
                    .stroke(Color.ink, style: StrokeStyle(lineWidth: 1.5, lineJoin: .round))
                    .frame(width: compact ? 28 : 40, height: compact ? 28 : 40)
                    .accessibilityHidden(true)
                // Compact (the Sign inspector) only states it: the canvas beside it explains what to do.
                Text(compact ? tr("status.none") : tr("token.empty.title")).font(.system(size: compact ? 16 : 20, weight: .medium, design: .serif)).foregroundStyle(Color.ink)
            }
            if !compact {
                Text(tr("token.empty.body")).foregroundStyle(Color.wool).fixedSize(horizontal: false, vertical: true)
            }
            CheckDriversButton(style: compact ? .link : .bordered)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// The token at the top of the Sign inspector, as a strip of the token card: band, holder, validity. Opens the
/// token panel.
struct TokenSummary: View {
    let token: TokenSnapshot
    let certificate: Certificate
    @Environment(AppModel.self) private var model

    private var urgent: Bool { certificate.isExpired || certificate.daysUntilExpiry() < 30 }

    var body: some View {
        Button { model.tokenPanelOpen = true } label: {
            HStack(spacing: 0) {
                EmbroideredBand(progress: 1).frame(width: 22)
                VStack(alignment: .leading, spacing: 3) {
                    Text(certificate.displayName)
                        .font(.system(size: 15, weight: .medium, design: .serif))
                        .foregroundStyle(Brand.linen)
                        .lineLimit(1).truncationMode(.tail)
                    HStack(spacing: 6) {
                        Text(tr("layout.token.until", Formatters.date(certificate.notAfter)))
                            .foregroundStyle(Brand.linen.opacity(0.72))
                        Spacer(minLength: 4)
                        Text(certificate.isExpired ? tr("token.expired") : tr("token.daysLeft", certificate.daysUntilExpiry()))
                            .fontWeight(.semibold)
                            .foregroundStyle(urgent ? Brand.redOnCharcoal : Brand.gold)
                            .monospacedDigit()
                    }
                    .font(.caption)
                    .lineLimit(1)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
            }
            .background(LinearGradient(colors: [Brand.charcoalLift, Brand.charcoal], startPoint: .top, endPoint: .bottom))
            .overlay(LinenWeave(color: Brand.linen, strength: 0.8))
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(Brand.cardEdge))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(tr("layout.token.help"))
        .accessibilityLabel(tr("layout.token.summary.a11y", certificate.displayName, Formatters.date(certificate.notAfter)))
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
                LabeledRow(label: tr("token.details.pin"), value: pinStatus, labelWidth: 120)
                LabeledRow(label: "PUK", value: pukStatus, labelWidth: 120)
                LabeledRow(label: tr("token.details.model"), value: [token.manufacturer, token.model].filter { !$0.isEmpty }.joined(separator: ", "), labelWidth: 120)
                LabeledRow(label: tr("token.details.serial"), value: token.serial, mono: true, labelWidth: 120)
                LabeledRow(label: tr("token.details.versions"), value: tr("token.details.versions.value", token.hardwareVersion, token.firmwareVersion), labelWidth: 120)
                if let total = token.totalMemory, let free = token.freeMemory {
                    LabeledRow(label: tr("token.details.memory"), value: tr("token.details.memory.value", size(free), size(total)), labelWidth: 120)
                }
                LabeledRow(label: tr("token.details.reader"), value: token.reader, labelWidth: 120)
                LabeledRow(label: tr("token.details.driver"), value: token.driver, mono: true, labelWidth: 120)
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
            HStack(spacing: 10) {
                Image(systemName: certificate.keyUsage.contains(.keyCertSign) ? "building.columns" : "person.text.rectangle")
                    .font(.title3.weight(.light)).foregroundStyle(Color.ink).frame(width: 22)
                VStack(alignment: .leading, spacing: 2) {
                    Text(certificate.displayName).font(.body.weight(.medium)).lineLimit(1)
                    Text([certificate.issuer.commonName ?? certificate.issuer.rfc2253, usage].filter { !$0.isEmpty }.joined(separator: ", "))
                        .font(.caption).foregroundStyle(Color.wool).lineLimit(1).truncationMode(.middle)
                }
                Spacer()
                if onCard {
                    Text(tr("card.shown")).font(.caption.weight(.medium)).foregroundStyle(Color.ink).lineLimit(1)
                        .padding(.horizontal, 8).padding(.vertical, 3)
                        .background(Color.inkFill.opacity(0.10), in: Capsule())
                }
                Image(systemName: "chevron.right").font(.caption.weight(.semibold)).foregroundStyle(Color.wool)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .overlay(alignment: .bottom) { Rectangle().fill(Color.hairline).frame(height: 1).padding(.leading, 42) }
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
