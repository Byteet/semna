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
    /// Charcoal thread: the brand ink, linen in dark mode (palette "Ie", see docs/brand.md).
    static let ink = dynamic(light: 0x1D1B1B, dark: 0xF3EEE4)
    /// Undyed wool: secondary text. 5.1:1 on linen and 7.6:1 on the dark canvas, where the system's translucent
    /// secondary label falls just under AA on the warm grounds.
    static let wool = dynamic(light: 0x6E6259, dark: 0xB0A69C)
    /// Embroidery red: tint, selection and primary buttons. White text on it clears 4.5:1 in both modes.
    static let inkFill = dynamic(light: 0xA3262A, dark: 0xB8343A)
    /// Embroidery red as text or a thin mark: the deep crimson on linen, the lighter crimson on the dark canvas.
    static let stitch = dynamic(light: 0xA3262A, dark: 0xE86E74)
    /// Gold thread: used sparingly, for emphasis and drop targets (3:1 or more against its ground).
    static let wax = dynamic(light: 0xA07416, dark: 0xD9AE4A)
    static let good = dynamic(light: 0x2A7044, dark: 0x4FC488)
    static let caution = dynamic(light: 0x9C4A08, dark: 0xF59E4B)
    /// Plum, never the brand red, so an error never reads as decoration. Always shown with an icon and words.
    static let danger = dynamic(light: 0x9E1F63, dark: 0xF27DB5)
    static let hairline = dynamic(light: 0xDDD4C4, dark: 0x3A3434)
    /// Linen: the window and the working canvas.
    static let canvas = dynamic(light: 0xF3EEE4, dark: 0x171515)
    /// Linen light: paper, panels, sheets.
    static let panel = dynamic(light: 0xFAF7F1, dark: 0x221F1F)
    /// Linen deep: the inspector column, a shade apart from the canvas like a side table.
    static let inspector = dynamic(light: 0xEAE3D6, dark: 0x1D1B1B)
    static let sidebarFill = inspector
    static let sidebarText = ink
}

/// The "Ie" palette for the token card, a dark physical object in both appearances, so most of its colours do not
/// change with the system appearance. Values from docs/brand.md, the single reference for every colour here.
enum Brand {
    static let charcoal = hex(0x1D1B1B)
    /// The card's top edge, a few percent lighter than charcoal.
    static let charcoalLift = hex(0x2B2827)
    static let linen = hex(0xF3EEE4)
    /// Embroidery red as sewn on linen. Deep crimson, never orange.
    static let red = hex(0xA3262A)
    /// The brand's dark-mode red (#E86E74): crimson that stays readable on charcoal, for warnings on the card.
    static let redOnCharcoal = hex(0xE86E74)
    /// Gold thread on charcoal (6.6:1 as text).
    static let gold = hex(0xC99A2E)
    /// Gold sewn on linen: the app gold (`Color.wax` in light mode), so the thread reads against the light ground.
    static let goldOnLinen = hex(0xA07416)
    /// The dark success green, for "connected" on the charcoal card.
    static let goodOnCharcoal = hex(0x4FC488)
    /// The dark error plum, for "PIN locked" on the card. Errors are never the brand red.
    static let dangerOnCharcoal = hex(0xF27DB5)
    static let wool = hex(0x6E6259)
    /// The card's shadow: charcoal in light mode, pure black in dark mode where charcoal would vanish.
    static let cardShadow = Color.dynamic(light: 0x1D1B1B, dark: 0x000000)
    /// A hairline around the card in dark mode, so it separates from the dark canvas.
    static let cardEdge = Color(nsColor: NSColor(name: nil) { a in
        a.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? NSColor(srgbRed: 0.95, green: 0.93, blue: 0.89, alpha: 0.10) : .clear
    })

    private static func hex(_ v: UInt32) -> Color {
        Color(.sRGB, red: Double(v >> 16 & 0xFF) / 255, green: Double(v >> 8 & 0xFF) / 255, blue: Double(v & 0xFF) / 255)
    }
}

/// The Semna mark as drawn in the app icon (same BrandMark geometry): the cross-stitched token on its
/// charcoal tile. Below 40 pt it switches to the simplified token so it stays crisp.
struct SemnaMark: View {
    var size: CGFloat = 28
    var style: BrandMark.Style = .tile
    var body: some View {
        Canvas { ctx, s in
            // GraphicsContext is y-down, as BrandMark expects.
            ctx.withCGContext { cg in
                BrandMark.draw(in: cg, rect: CGRect(origin: .zero, size: s), style: style)
            }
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
