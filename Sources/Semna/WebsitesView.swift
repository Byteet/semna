import AppKit
import SemnaCore
import SwiftUI

/// Site-uri: the allowed websites as a grid of tiles with their consent state, and the requests they sent as a
/// timeline beside it. The link itself (on or off, MoldSign Server replaced or restored) heads the inspector.
struct WebsitesView: View {
    @Environment(BrowserLinkController.self) private var link

    var body: some View {
        Workbench {
            canvas
        } inspector: {
            WebsitesInspector()
        }
        .task {
            while !Task.isCancelled {
                link.refreshActivity()
                link.markProblemsSeen()
                try? await Task.sleep(for: .seconds(2))
            }
        }
        // Allowed sites without an icon yet (or with one older than 30 days) get one, only while this screen is open.
        .onAppear {
            link.allowedSites.forEach { SiteIconStore.shared.refreshIfNeeded($0) }
        }
    }

    private var canvas: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                CanvasHeading(title: tr("link.title"), subtitle: tr("sites.explain"))
                SitesColumns()
            }
            .padding(.horizontal, 28)
            .padding(.top, 22)
            .padding(.bottom, 24)
        }
        .scrollContentBackground(.hidden)
    }
}

/// The allowed sites and the activity: side by side when the canvas has room (sites at least 340, activity 290, 28
/// between, 28 + 28 of margin), else one above the other. Decided from the canvas width rather than by ViewThatFits,
/// which measured the lazy grid of tiles over and over.
private struct SitesColumns: View {
    @Environment(\.canvasWidth) private var canvasWidth
    var body: some View {
        if canvasWidth >= 340 + 28 + 290 + 56 {
            HStack(alignment: .top, spacing: 28) {
                AllowedSitesGrid().frame(minWidth: 340, maxWidth: .infinity, alignment: .topLeading)
                ActivityTimeline().frame(width: 290)
            }
        } else {
            VStack(alignment: .leading, spacing: 28) {
                AllowedSitesGrid()
                ActivityTimeline()
            }
        }
    }
}

/// A small heading inside the canvas, for its two columns.
private struct ColumnHeading<Trailing: View>: View {
    let title: String
    @ViewBuilder var trailing: Trailing
    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title).font(.system(size: 17, weight: .medium, design: .serif)).foregroundStyle(Color.ink).accessibilityAddTraits(.isHeader)
            Spacer(minLength: 8)
            trailing
        }
    }
}

// MARK: - Allowed sites

struct AllowedSitesGrid: View {
    @Environment(BrowserLinkController.self) private var link
    @State private var adding = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            ColumnHeading(title: tr("link.sites")) {
                Text(tr("layout.sites.count", link.allowedSites.count)).font(.caption).foregroundStyle(Color.wool)
            }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 150, maximum: 240), spacing: 12, alignment: .top)], alignment: .leading, spacing: 12) {
                ForEach(link.allowedSites, id: \.self) { site in
                    SiteTile(site: site)
                }
                Button { adding = true } label: {
                    VStack(alignment: .leading, spacing: 8) {
                        Image(systemName: "plus").font(.system(size: 18, weight: .medium)).frame(width: 32, height: 32)
                            .background(Color.ink.opacity(0.06), in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                        Text(tr("layout.sites.add")).font(.body.weight(.medium))
                        Text(tr("layout.sites.add.hint")).font(.caption).foregroundStyle(Color.wool).fixedSize(horizontal: false, vertical: true)
                    }
                    .foregroundStyle(Color.ink)
                    .padding(12)
                    .frame(maxWidth: .infinity, minHeight: 118, alignment: .topLeading)
                    .overlay(RoundedRectangle(cornerRadius: 4, style: .continuous).strokeBorder(Color.hairline, lineWidth: 1))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .popover(isPresented: $adding, arrowEdge: .bottom) { AddSitePopover { adding = false } }
                .accessibilityLabel(tr("layout.sites.add"))
            }
            if link.allowedSites.isEmpty { Hint(tr("sites.empty")) }
            Hint(tr("sites.icons"))
        }
    }
}

/// One allowed website: its icon, address and whether it may read your certificate.
private struct SiteTile: View {
    let site: String
    @Environment(BrowserLinkController.self) private var link
    private var host: String { URL(string: site)?.host ?? site }
    private var shared: Bool { link.sharedSites.contains(site) }

    var body: some View {
        PaperSheet(padding: 12) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .top) {
                    SiteIconView(origin: site, size: 32)
                    Spacer(minLength: 4)
                    Menu {
                        if shared { Button(tr("sites.consent.stop")) { link.stopSharing(site) } }
                        Button(tr("activity.remove"), role: .destructive) { link.removeSite(site) }
                    } label: {
                        Image(systemName: "ellipsis").frame(width: 20, height: 20)
                    }
                    .menuStyle(.borderlessButton)
                    .menuIndicator(.hidden)
                    .fixedSize()
                    .accessibilityLabel(tr("layout.sites.actions", host))
                }
                Text(host).font(.body.weight(.medium)).foregroundStyle(Color.ink).lineLimit(1).truncationMode(.middle).textSelection(.enabled)
                Label {
                    Text(shared ? tr("sites.consent.yes") : tr("sites.consent.no")).fixedSize(horizontal: false, vertical: true)
                } icon: {
                    Image(systemName: shared ? "person.text.rectangle.fill" : "hand.raised").foregroundStyle(shared ? Color.good : Color.wool)
                }
                .font(.caption)
                .foregroundStyle(Color.wool)
            }
            .frame(maxWidth: .infinity, minHeight: 94, alignment: .topLeading)
        }
        .contextMenu {
            if shared { Button(tr("sites.consent.stop")) { link.stopSharing(site) } }
            Button(tr("activity.remove"), role: .destructive) { link.removeSite(site) }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("\(host), \(shared ? tr("sites.consent.yes") : tr("sites.consent.no"))")
    }
}

/// Adds a website: an exact https address, or one from MoldSign's list, confirmed before it is allowed.
private struct AddSitePopover: View {
    let onDone: () -> Void
    @Environment(BrowserLinkController.self) private var link
    @State private var input = ""
    @State private var problem: String?
    @State private var pendingAdd: String?

    private var suggestions: [String] { AllowedSites.suggestions.filter { !link.allowedSites.contains($0) } }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(tr("layout.sites.add")).font(.system(size: 17, weight: .medium, design: .serif))
            HStack {
                TextField(tr("sites.placeholder"), text: $input, prompt: Text(tr("sites.placeholder")))
                    .labelsHidden()
                    .textFieldStyle(.roundedBorder)
                    .onSubmit(add)
                Button(tr("activity.add.save"), action: add).disabled(input.trimmingCharacters(in: .whitespaces).isEmpty)
            }
            if let problem { Notice(tone: .caution, text: problem) }
            if !suggestions.isEmpty {
                Text(tr("sites.suggestions")).font(.subheadline.weight(.semibold)).foregroundStyle(Color.wool)
                ScrollView {
                    VStack(alignment: .leading, spacing: 2) {
                        ForEach(suggestions, id: \.self) { site in
                            Button { pendingAdd = site } label: {
                                Text(URL(string: site)?.host ?? site).frame(maxWidth: .infinity, alignment: .leading).padding(.vertical, 4).contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .frame(maxHeight: 180)
            }
        }
        .padding(16)
        .frame(width: 360)
        .confirmationDialog(tr("sites.confirm.title", (pendingAdd.flatMap { URL(string: $0)?.host }) ?? ""), isPresented: Binding(get: { pendingAdd != nil }, set: { if !$0 { pendingAdd = nil } }), titleVisibility: .visible) {
            Button(tr("activity.add.save")) {
                if let site = pendingAdd { link.addSite(site) }
                pendingAdd = nil
                input = ""
                onDone()
            }
            Button(tr("common.cancel"), role: .cancel) { pendingAdd = nil }
        } message: {
            Text(tr("sites.confirm.body"))
        }
    }

    private func add() {
        problem = nil
        switch AllowedSites.normalize(input) {
        case .success(let origin):
            if link.allowedSites.contains(origin) { input = "" } else { pendingAdd = origin }
        case .failure(.notHTTPS): problem = tr("sites.err.https")
        case .failure(.wildcard): problem = tr("sites.err.wildcard")
        case .failure(.notAWebsite): problem = tr("sites.err.invalid")
        }
    }
}

// MARK: - Activity

/// Requests from websites, newest first, on a stitched timeline.
struct ActivityTimeline: View {
    @Environment(BrowserLinkController.self) private var link
    @State private var adding = false
    @State private var confirmingClear = false

    /// Blocked websites are listed in the inspector.
    private var shown: [WebsiteEvent] { link.events.filter { $0.outcome != .blocked } }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            ColumnHeading(title: tr("activity.title")) {
                Menu {
                    Button(tr("activity.add")) { adding = true }
                    Divider()
                    Button(tr("activity.clear"), role: .destructive) { confirmingClear = true }.disabled(shown.isEmpty)
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
                .menuStyle(.borderlessButton)
                .menuIndicator(.hidden)
                .fixedSize()
                .accessibilityLabel(tr("layout.sites.activityActions"))
            }
            if shown.isEmpty {
                Text(tr("activity.empty")).foregroundStyle(Color.wool)
            } else {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(Array(shown.prefix(25).enumerated()), id: \.element.id) { i, event in
                        HStack(alignment: .top, spacing: 10) {
                            VStack(spacing: 2) {
                                SiteIconView(origin: event.origin, size: 22)
                                if i < min(shown.count, 25) - 1 {
                                    RunningStitchLine(color: .hairline).frame(width: 22).frame(maxHeight: .infinity)
                                }
                            }
                            ActivityRow(event: event, showsIcon: false).padding(.bottom, 14)
                        }
                        .contextMenu {
                            if event.outcome == .delivered {
                                Button(tr("activity.markAccepted")) {
                                    link.activity.update(event.id) { $0.outcome = .siteAccepted }
                                    link.refreshEvents()
                                }
                            }
                            if let id = event.requestID {
                                Button(tr("common.copy")) {
                                    NSPasteboard.general.clearContents()
                                    NSPasteboard.general.setString(id, forType: .string)
                                }
                            }
                            Button(tr("activity.remove"), role: .destructive) {
                                link.activity.remove([event.id])
                                link.refreshEvents()
                            }
                        }
                    }
                }
            }
            Hint(tr("activity.limits"))
        }
        .sheet(isPresented: $adding) { AddSiteErrorSheet() }
        .confirmationDialog(tr("activity.clear"), isPresented: $confirmingClear, titleVisibility: .visible) {
            Button(tr("activity.clear"), role: .destructive) {
                link.activity.clearActivity()
                link.refreshEvents()
            }
            Button(tr("common.cancel"), role: .cancel) {}
        }
    }
}

struct ActivityRow: View {
    let event: WebsiteEvent
    var showsIcon = true

    private var symbol: String {
        switch event.outcome {
        case .waiting: "hourglass"
        case .signed: "signature"
        case .delivered: "paperplane.fill"
        case .siteAccepted: "checkmark.seal.fill"
        case .cancelled: "xmark.circle"
        case .expired: "clock.badge.exclamationmark"
        case .blocked: "hand.raised.fill"
        case .failed, .refused, .siteError: "exclamationmark.octagon.fill"
        }
    }
    private var color: Color {
        switch event.outcome {
        case .delivered, .siteAccepted: .good
        case .waiting, .signed, .cancelled: .wool
        case .expired, .blocked: .caution
        case .failed, .refused, .siteError: .danger
        }
    }
    private var details: String {
        var parts: [String] = [event.host]
        if let f = event.signFormat { parts.append(f) }
        if let size = event.documentSize { parts.append(ByteCountFormatter.string(fromByteCount: Int64(size), countStyle: .file)) }
        return parts.joined(separator: ", ")
    }

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            if showsIcon { SiteIconView(origin: event.origin, size: 22) }
            VStack(alignment: .leading, spacing: 2) {
                Label { Text(tr("activity.outcome.\(event.outcome.rawValue)")).font(.body.weight(.medium)) } icon: {
                    Image(systemName: symbol).foregroundStyle(color)
                }
                if let m = event.message, !m.isEmpty { Text(m).fixedSize(horizontal: false, vertical: true) }
                if let r = event.reason { Text(tr("activity.reason.\(r.rawValue)")).font(.callout).foregroundStyle(Color.wool) }
                if event.alreadySignedByYou { Text(tr("activity.flag.alreadySigned")).font(.callout).foregroundStyle(Color.caution) }
                Text("\(Formatters.compactDate(event.date)), \(details)").font(.caption).foregroundStyle(Color.wool).fixedSize(horizontal: false, vertical: true)
                if let id = event.requestID {
                    Text("\(tr("activity.requestID")): \(id)").font(.system(.caption, design: .monospaced)).foregroundStyle(Color.wool).textSelection(.enabled).lineLimit(1).truncationMode(.middle)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, 2)
    }
}

// MARK: - Inspector

/// The link on or off, its state and what it needs, then MoldSign Server, start at login, stamps, blocked sites
/// and the technical log.
private struct WebsitesInspector: View {
    @Environment(BrowserLinkController.self) private var link
    @State private var pendingAllow: String?

    private var enabled: Binding<Bool> { Binding(get: { link.isEnabled }, set: { link.setEnabled($0) }) }

    private var stateText: String {
        switch link.status {
        case .off: tr("link.state.off")
        case .starting: tr("link.state.starting")
        case .on: tr("link.state.on")
        case .needsTrust: tr("link.state.untrusted")
        case .portBusy: tr("link.state.busy")
        case .failed: tr("link.state.failed")
        }
    }
    private var stateColor: Color {
        switch link.status {
        case .on: .good
        case .off, .starting: .wool
        case .needsTrust, .portBusy: .caution
        case .failed: .danger
        }
    }
    private var stateSymbol: String {
        switch link.status {
        case .on: "checkmark.circle.fill"
        case .off: "circle"
        case .starting: "ellipsis.circle"
        case .needsTrust, .portBusy: "exclamationmark.triangle.fill"
        case .failed: "exclamationmark.octagon.fill"
        }
    }

    var body: some View {
        InspectorSection(title: tr("layout.sites.link")) {
            OptionToggle(title: tr("link.toggle"), isOn: enabled)
            Label { Text(stateText) } icon: { Image(systemName: stateSymbol).foregroundStyle(stateColor) }
                .font(.callout)
            if case .failed(let why) = link.status { Hint(why) }
            Hint(tr("link.about"))
            if link.status == .needsTrust {
                Hint(tr("link.trust.explain"), tone: .ink)
                Button(tr("link.trust.button")) { link.trustCertificate() }
            }
            if let p = link.problem { Notice(tone: .danger, text: p) }
        }
        InspectorSection(title: "MoldSign Server") {
            if link.status == .portBusy {
                Hint(tr("link.replace.explain"), tone: .ink)
                Button(tr("link.replace.button")) { link.replaceMoldSignServer() }
            }
            if link.moldSignReplaced {
                Hint(tr("link.parked"))
                Button(tr("link.restore.button")) { link.restoreMoldSignServer() }
            } else if link.status != .portBusy {
                Hint(tr("layout.sites.moldsign.none"))
            }
        }
        InspectorSection(title: tr("settings.startup")) {
            OptionToggle(title: tr("link.login"), hint: tr("link.login.hint"), isOn: Binding(get: { link.startsAtLogin }, set: { link.setStartsAtLogin($0) }))
        }
        InspectorSection(title: tr("layout.section.stamp")) {
            WebsiteStampToggle()
        }
        InspectorSection(title: tr("blocked.title")) {
            if link.blockedSites.isEmpty {
                Hint(tr("blocked.empty"))
            } else {
                Hint(tr("blocked.explain"))
                ForEach(link.blockedSites) { site in
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Image(systemName: "hand.raised.fill").font(.caption).foregroundStyle(Color.caution).accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 2) {
                            // The page supplies this text, so it is shown as plain text on one line.
                            Text(verbatim: site.origin).font(.callout).lineLimit(1).truncationMode(.middle).textSelection(.enabled)
                            Text(tr("blocked.attempts", site.attempts, Formatters.date(site.last, time: true))).font(.caption).foregroundStyle(Color.wool)
                            HStack(spacing: 12) {
                                if let origin = canAllow(site.origin) {
                                    Button(tr("blocked.allow")) { pendingAllow = origin }.buttonStyle(.inlineLink)
                                }
                                Button(tr("activity.remove")) { link.removeBlocked(site.origin) }.buttonStyle(.inlineLink)
                            }
                            .font(.caption)
                        }
                    }
                }
            }
        }
        InspectorSection(divider: false) {
            DisclosureGroup(tr("activity.technical")) {
                VStack(alignment: .leading, spacing: 6) {
                    if link.entries.isEmpty {
                        Text(tr("link.activity.empty")).font(.caption).foregroundStyle(Color.wool)
                    } else {
                        ForEach(link.entries.suffix(8).reversed()) { e in
                            HStack(spacing: 6) {
                                Text("\(e.status)").font(.system(.caption, design: .monospaced)).foregroundStyle(e.status < 400 ? Color.good : Color.danger)
                                Text("\(e.method) \(e.path)").font(.system(.caption, design: .monospaced)).lineLimit(1).truncationMode(.middle)
                            }
                        }
                    }
                    HStack {
                        Button(tr("link.activity.copy")) {
                            NSPasteboard.general.clearContents()
                            NSPasteboard.general.setString(link.activityReport, forType: .string)
                        }
                        .disabled(link.entries.isEmpty)
                        Spacer()
                        Button(tr("link.reset"), role: .destructive) { link.removeCertificate() }
                    }
                    .controlSize(.small)
                    .padding(.top, 4)
                }
                .padding(.top, 6)
            }
        }
        .confirmationDialog(tr("sites.confirm.title", (pendingAllow.flatMap { URL(string: $0)?.host }) ?? ""), isPresented: Binding(get: { pendingAllow != nil }, set: { if !$0 { pendingAllow = nil } }), titleVisibility: .visible) {
            Button(tr("activity.add.save")) {
                if let site = pendingAllow { link.addSite(site) }
                pendingAllow = nil
            }
            Button(tr("common.cancel"), role: .cancel) { pendingAllow = nil }
        } message: {
            Text(tr("sites.confirm.body"))
        }
    }

    private func canAllow(_ origin: String) -> String? {
        if case .success(let normalized) = AllowedSites.normalize(origin) { return normalized }
        return nil
    }
}
