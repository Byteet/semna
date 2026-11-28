import AppKit
import SemnaCore
import SwiftUI

extension Color {
    static func dynamic(light: UInt32, dark: UInt32) -> Color {
        Color(nsColor: NSColor(name: nil) { appearance in
            let isDark = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
            let v = isDark ? dark : light
            return NSColor(srgbRed: CGFloat(v >> 16 & 0xFF) / 255, green: CGFloat(v >> 8 & 0xFF) / 255, blue: CGFloat(v & 0xFF) / 255, alpha: 1)
        })
    }
    /// Sealing ink: the brand's deep indigo, lifted in dark mode so it stays readable.
    static let ink = dynamic(light: 0x1B1F5C, dark: 0xA9B0FF)
    static let inkFill = dynamic(light: 0x23287A, dark: 0x5A62E0)
    /// Sealing wax: used sparingly, for the full stop in the mark and for primary emphasis.
    static let wax = dynamic(light: 0xD84329, dark: 0xFF7558)
    static let good = dynamic(light: 0x1E7F4F, dark: 0x4FD08F)
    static let caution = dynamic(light: 0xA86A00, dark: 0xF2B84B)
    static let danger = dynamic(light: 0xB8321E, dark: 0xFF7558)
    static let hairline = dynamic(light: 0xE3E2EC, dark: 0x34354A)
    static let canvas = dynamic(light: 0xF8F7F4, dark: 0x16171F)
    static let panel = dynamic(light: 0xFFFFFF, dark: 0x1F2029)
    static let sidebarFill = dynamic(light: 0xEFEEE9, dark: 0x1B1C25)
    static let sidebarText = dynamic(light: 0x20223A, dark: 0xE9E9F2)
}

struct SemnaMark: View {
    var size: CGFloat = 28
    var body: some View {
        Canvas { ctx, s in
            let r = CGRect(origin: .zero, size: s)
            ctx.fill(Path(BrandMark.ring(in: r)).applying(.flip(height: s.height)), with: .color(.inkFill))
            ctx.fill(Path(BrandMark.stroke(in: r)).applying(.flip(height: s.height)), with: .color(.white))
            let d = BrandMark.dot(in: r)
            ctx.fill(Path(ellipseIn: CGRect(x: d.minX, y: s.height - d.maxY, width: d.width, height: d.height)), with: .color(Color(red: 1, green: 0.48, blue: 0.36)))
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

extension CGAffineTransform {
    static func flip(height: CGFloat) -> CGAffineTransform { CGAffineTransform(a: 1, b: 0, c: 0, d: -1, tx: 0, ty: height) }
}

/// Standard page frame: serif display title, one line of purpose, then content.
struct Page<Content: View>: View {
    let title: String
    let subtitle: String
    @ViewBuilder var content: Content
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(title).font(.system(size: 30, weight: .medium, design: .serif)).foregroundStyle(.primary)
                    Text(subtitle).font(.title3).foregroundStyle(.secondary)
                }
                content
            }
            .padding(32)
            .frame(maxWidth: 860, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .center)
        }
        .scrollContentBackground(.hidden)
        .background(Color.canvas)
    }
}

struct Card<Content: View>: View {
    var padding: CGFloat = 20
    @ViewBuilder var content: Content
    var body: some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.panel, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Color.hairline))
    }
}

struct SectionLabel: View {
    let text: String
    var body: some View {
        Text(text).font(.subheadline.weight(.semibold)).foregroundStyle(.secondary)
    }
}

struct Notice: View {
    enum Tone { case info, caution, danger, good }
    let tone: Tone
    let text: String
    private var color: Color {
        switch tone { case .info: .ink; case .caution: .caution; case .danger: .danger; case .good: .good }
    }
    private var symbol: String {
        switch tone { case .info: "info.circle.fill"; case .caution: "exclamationmark.triangle.fill"; case .danger: "exclamationmark.octagon.fill"; case .good: "checkmark.circle.fill" }
    }
    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Image(systemName: symbol).foregroundStyle(color)
            Text(text).fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(12)
        .background(color.opacity(0.09), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }
}

/// Large drop target. Used on every screen that starts from a file.
struct DropZone: View {
    let symbol: String
    let hint: String
    var allowsMultiple = false
    var contentTypes: [String]? = nil
    let onFiles: ([URL]) -> Void
    @State private var targeted = false

    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: symbol)
                .font(.system(size: 38, weight: .light))
                .foregroundStyle(targeted ? Color.wax : Color.ink)
                .symbolEffect(.bounce, value: targeted)
            VStack(spacing: 4) {
                Text(tr("common.drop")).font(.title3.weight(.medium))
                Text(hint).foregroundStyle(.secondary)
            }
            Button(tr("common.choose")) {
                let urls = Panels.open(multiple: allowsMultiple)
                if !urls.isEmpty { onFiles(urls) }
            }
            .buttonStyle(.bordered)
            .controlSize(.large)
        }
        .frame(maxWidth: .infinity, minHeight: 280)
        .background(targeted ? Color.wax.opacity(0.06) : Color.panel, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(targeted ? Color.wax : Color.hairline, style: StrokeStyle(lineWidth: targeted ? 2 : 1.5, dash: [7, 6]))
        )
        .animation(.easeOut(duration: 0.15), value: targeted)
        .dropDestination(for: URL.self) { urls, _ in
            let files = urls.filter { $0.isFileURL }
            guard !files.isEmpty else { return false }
            onFiles(allowsMultiple ? files : [files[0]])
            return true
        } isTargeted: { targeted = $0 }
    }
}

struct FileChip: View {
    let url: URL
    var onRemove: (() -> Void)? = nil
    var body: some View {
        HStack(spacing: 10) {
            Image(nsImage: NSWorkspace.shared.icon(forFile: url.path)).resizable().frame(width: 28, height: 28)
            VStack(alignment: .leading, spacing: 1) {
                Text(url.lastPathComponent).lineLimit(1).truncationMode(.middle)
                Text(Formatters.fileSize(url)).font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            if let onRemove {
                Button(action: onRemove) { Image(systemName: "xmark.circle.fill") }
                    .buttonStyle(.plain).foregroundStyle(.tertiary)
            }
        }
    }
}

struct LabeledRow: View {
    let label: String
    let value: String
    var mono = false
    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 16) {
            Text(label).foregroundStyle(.secondary).frame(width: 150, alignment: .leading)
            Text(value).font(mono ? .system(.callout, design: .monospaced) : .body).textSelection(.enabled)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
    }
}

enum Formatters {
    static func date(_ d: Date, time: Bool = false) -> String {
        d.formatted(Date.FormatStyle(date: .long, time: time ? .shortened : .omitted).locale(Lang.current.locale))
    }
    static func compactDate(_ d: Date) -> String {
        d.formatted(Date.FormatStyle(date: .numeric, time: .shortened).locale(Lang.current.locale))
    }
    static func fileSize(_ url: URL) -> String {
        let size = (try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
        return ByteCountFormatter.string(fromByteCount: Int64(size), countStyle: .file)
    }
    static func fingerprint(_ d: Data) -> String {
        let hex = d.hex.uppercased()
        return stride(from: 0, to: hex.count, by: 2).map { i -> String in
            let a = hex.index(hex.startIndex, offsetBy: i)
            return String(hex[a..<hex.index(a, offsetBy: 2)])
        }.joined(separator: ":")
    }
}

enum Panels {
    @MainActor static func open(multiple: Bool = false, directories: Bool = false, message: String? = nil, directory: URL? = nil) -> [URL] {
        let p = NSOpenPanel()
        p.message = message
        p.directoryURL = directory
        p.canCreateDirectories = directories
        p.allowsMultipleSelection = multiple
        p.canChooseFiles = !directories
        p.canChooseDirectories = directories
        return p.runModal() == .OK ? p.urls : []
    }
    @MainActor static func save(suggested: String, directory: URL?) -> URL? {
        let p = NSSavePanel()
        p.nameFieldStringValue = suggested
        p.directoryURL = directory
        p.canCreateDirectories = true
        return p.runModal() == .OK ? p.url : nil
    }
}

extension Error {
    /// The user's language for everything the app itself says. System errors are already localised by macOS.
    var message: String {
        guard let e = self as? SemnaError else { return localizedDescription }
        switch e {
        case .driverLoad(let s): return tr("err.driverLoad", s)
        case .pkcs11(let f, let rv): return tr("err.pkcs11", "\(f), \(PKCS11.name(of: rv))")
        case .wrongPIN: return tr("pin.wrong")
        case .pinLocked: return tr("err.pinLocked")
        case .pukLocked: return tr("err.pukLocked")
        case .pinLength: return tr("err.pinLength")
        case .pinRejected: return tr("err.pinRejected")
        case .tokenRemoved: return tr("err.tokenRemoved")
        case .keyNotFound: return tr("err.keyNotFound")
        case .unsupportedKey: return tr("err.unsupportedKey")
        case .pdfEncrypted: return tr("err.pdfEncrypted")
        case .pdfCertified: return tr("err.pdfCertified")
        case .pdfMalformed(let s): return tr("err.pdfMalformed", s)
        case .signatureMalformed(let s): return tr("err.signatureMalformed", s)
        case .wrongPassword: return tr("err.wrongPassword")
        case .legacyEncryption: return tr("err.legacyEncryption")
        case .notARecipient: return tr("err.notARecipient")
        case .malformedFile(let s): return tr("err.malformedFile", s)
        case .timestampFailed(let s): return tr("err.timestampFailed", s)
        case .certificateRevoked(let s): return tr("err.revoked", s)
        case .revocationUnavailable: return tr("err.noRevocation")
        case .onlySignature: return tr("err.onlySignature")
        case .counterSigned: return tr("err.counterSigned")
        case .cannotCounterSign: return tr("err.cannotCounterSign")
        case .refused(let s), .io(let s): return Strings.translate(english: s)
        }
    }
}
