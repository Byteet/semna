import SemnaCore
import SwiftUI

/// The Settings tabs. The chosen one is kept, so "Check drivers" can open Settings straight on Drivers.
enum SettingsTab: String {
    case general, signing, pins, drivers
    static let key = "settingsTab"
}

struct SettingsView: View {
    @AppStorage(SettingsTab.key) private var tab = SettingsTab.general.rawValue
    var body: some View {
        TabView(selection: $tab) {
            GeneralSettings().tabItem { Label(tr("settings.general"), systemImage: "gearshape") }.tag(SettingsTab.general.rawValue)
            SigningSettings().tabItem { Label(tr("settings.signing"), systemImage: "signature") }.tag(SettingsTab.signing.rawValue)
            SavedPINSettings().tabItem { Label(tr("savedPins.tab"), systemImage: "touchid") }.tag(SettingsTab.pins.rawValue)
            DriverSettings().tabItem { Label(tr("settings.drivers"), systemImage: "cpu") }.tag(SettingsTab.drivers.rawValue)
        }
        .frame(width: 620)
        .tint(.inkFill)
    }
}

struct GeneralSettings: View {
    @Environment(AppModel.self) private var model
    @AppStorage("keepHistory") private var keepHistory = true
    var body: some View {
        @Bindable var model = model
        Form {
            Section {
                Picker(tr("settings.language"), selection: $model.language) {
                    ForEach(Lang.allCases) { Text($0.label).tag($0.rawValue) }
                }
                Toggle(tr("settings.keepHistory"), isOn: $keepHistory)
                SpotlightSetting()
                LabeledContent("Semna \(AppInfo.version)") {
                    Text(tr("settings.about")).foregroundStyle(.secondary).multilineTextAlignment(.trailing)
                }
            }
            StartupSettingsSection()
            UpdateSettingsSection()
        }
        .formStyle(.grouped)
        .frame(height: 600)
    }
}

struct SigningSettings: View {
    @Environment(AppModel.self) private var model
    @AppStorage("algorithm") private var algorithm = SignatureAlgorithm.standard.name
    @AppStorage("tsaServer") private var tsa = Timestamp.defaultServer
    @AppStorage("defaultReason") private var reason = tr("stamp.reason.default")
    @AppStorage("defaultLocation") private var location = "Moldova"
    @AppStorage("checkRevocation") private var revocation = true
    @AppStorage("proxyEnabled") private var proxyEnabled = false
    @AppStorage("proxyHost") private var proxyHost = ""
    @AppStorage("proxyPort") private var proxyPort = 8080
    var body: some View {
        Form {
            Picker(tr("settings.defaultAlgorithm"), selection: $algorithm) {
                ForEach(SignatureAlgorithm.available(pss: model.tokens.contains(where: \.supportsPSS))) { a in
                    Text(a == .standard ? tr("sign.algorithm.recommended", a.name) : a.name).tag(a.name)
                }
            }
            TextField(tr("settings.defaultReason"), text: $reason)
            TextField(tr("settings.defaultLocation"), text: $location)
            LabeledContent(tr("settings.tsa")) {
                VStack(alignment: .trailing, spacing: 6) {
                    TextField("", text: $tsa).labelsHidden()
                    if tsa != Timestamp.defaultServer {
                        Button(tr("settings.tsa.reset")) { tsa = Timestamp.defaultServer }.buttonStyle(.link)
                    }
                }
            }
            Toggle(tr("settings.revocation"), isOn: $revocation)
            Section { SignedCopiesSetting() }
            Section(tr("settings.proxy")) {
                Toggle(tr("settings.proxy.use"), isOn: $proxyEnabled)
                if proxyEnabled {
                    TextField(tr("settings.proxy.host"), text: $proxyHost)
                    TextField(tr("settings.proxy.port"), value: $proxyPort, format: .number.grouping(.never))
                }
                Text(tr("settings.proxy.hint")).font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
        }
        .formStyle(.grouped)
        .frame(height: 580)
    }
}

struct DriverSettings: View {
    @Environment(AppModel.self) private var model
    @AppStorage("driverFolder") private var folder = ""

    /// True when no driver at all could be loaded, which is the usual state right after installing Semna.
    private var nothingFound: Bool { !model.drivers.contains { $0.state != .missing } }

    var body: some View {
        Form {
            Section {
                HStack(spacing: 8) {
                    Image(systemName: "checkmark.seal.fill").foregroundStyle(Color.good)
                    #if arch(arm64)
                    Text(tr("status.native"))
                    #else
                    Text(TokenManager.isTranslated ? tr("status.rosetta") : tr("status.intel"))
                    #endif
                }
                LabeledContent(tr("settings.folder")) {
                    HStack {
                        Text(folder.isEmpty ? tr("settings.folder.none") : folder).lineLimit(1).truncationMode(.middle).foregroundStyle(.secondary)
                        Button(tr("settings.change")) {
                            if let url = Panels.open(directories: true).first {
                                folder = url.path
                                model.changeDriverFolder(url)
                            }
                        }
                        if !folder.isEmpty {
                            Button(tr("settings.folder.clear")) {
                                folder = ""
                                model.changeDriverFolder(nil)
                            }
                        }
                    }
                }
                Text(tr("settings.folder.hint")).font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
            if nothingFound {
                Section {
                    VStack(alignment: .leading, spacing: 6) {
                        Label(tr("driver.none.title"), systemImage: "exclamationmark.triangle.fill")
                            .foregroundStyle(Color.caution).font(.headline)
                        Text(tr("driver.none.body")).fixedSize(horizontal: false, vertical: true)
                        Link(tr("driver.download"), destination: Strings.driversURL)
                    }
                }
            }
            Section {
                ForEach(model.drivers) { d in
                    VStack(alignment: .leading, spacing: 3) {
                        HStack {
                            Image(systemName: symbol(d)).foregroundStyle(color(d))
                            VStack(alignment: .leading, spacing: 1) {
                                if let vendor = d.vendor { Text(vendor) }
                                Text(d.file).font(.system(d.vendor == nil ? .body : .caption, design: .monospaced))
                                    .foregroundStyle(d.vendor == nil ? .primary : .secondary)
                            }
                            Spacer()
                            Text(status(d)).foregroundStyle(.secondary)
                        }
                        if !d.path.isEmpty, d.state != .missing {
                            Text(tr("driver.foundAt", sourceText(d), d.path))
                                .font(.caption).foregroundStyle(.secondary).textSelection(.enabled)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        if case .noNativeSlice(let a) = d.state {
                            Text(TokenManager.processArchitecture == "arm64" ? tr("driver.noSlice.arm", a) : tr("driver.noSlice.intel", a))
                                .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                        }
                        if case .failed(let why) = d.state { Text(why).font(.caption).foregroundStyle(.secondary) }
                        if let issue = d.lastIssue { Text(issue).font(.caption).foregroundStyle(.secondary) }
                        ForEach(d.refused, id: \.self) { path in
                            Text(tr("driver.refused", path)).font(.caption).foregroundStyle(Color.caution)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        if d.source == .added {
                            Button(tr("driver.remove")) { model.removeDriver(d.path) }.buttonStyle(.link)
                        }
                    }
                }
                if !nothingFound {
                    Link(tr("driver.download"), destination: Strings.driversURL).font(.caption)
                }
            }
            Section {
                Button(tr("driver.add")) {
                    if let url = Panels.open().first { model.addDriver(url) }
                }
                Text(tr("driver.add.hint")).font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
            HStack {
                Spacer()
                Button(tr("settings.copyReport")) {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(report, forType: .string)
                }
            }
        }
        .formStyle(.grouped)
        .frame(height: 540)
    }

    private func symbol(_ d: DriverStatus) -> String {
        switch d.state {
        case .ready: "checkmark.circle.fill"
        case .missing: "questionmark.circle"
        case .noNativeSlice: "exclamationmark.triangle.fill"
        case .failed: "xmark.octagon.fill"
        }
    }
    private func color(_ d: DriverStatus) -> Color {
        switch d.state {
        case .ready: .good
        case .missing: .secondary
        case .noNativeSlice: .caution
        case .failed: .danger
        }
    }
    private func status(_ d: DriverStatus) -> String {
        switch d.state {
        case .ready: "\(tr("driver.ready")), PKCS#11 \(d.cryptoki ?? "?"), \(tr("driver.slots", d.slotCount))"
        case .missing: tr("driver.missing")
        case .noNativeSlice(let archs): archs
        case .failed: tr("driver.failed")
        }
    }
    private func sourceText(_ d: DriverStatus) -> String {
        switch d.source {
        case .folder: tr("driver.source.folder")
        case .bundled: tr("driver.source.bundled")
        case .installed: tr("driver.source.installed")
        case .added, nil: tr("driver.source.added")
        }
    }
    private var report: String {
        var lines = ["Semna \(AppInfo.version) on macOS \(ProcessInfo.processInfo.operatingSystemVersionString), \(TokenManager.processArchitecture)\(TokenManager.isTranslated ? " (Rosetta)" : "")", "Tokens: \(model.tokens.count)"]
        for d in model.drivers {
            lines.append("\(d.file): \(d.state) source=\(d.source?.rawValue ?? "-") cryptoki=\(d.cryptoki ?? "-") slots=\(d.slotCount) issue=\(d.lastIssue ?? "-") refused=\(d.refused.count)")
        }
        return lines.joined(separator: "\n")
    }
}

enum AppInfo {
    static var version: String { Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "dev" }
}
