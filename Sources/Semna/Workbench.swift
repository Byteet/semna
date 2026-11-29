import AppKit
import PDFKit
import SemnaCore
import SwiftUI

// The workbench: every screen is a canvas (the work, left-aligned, about two thirds) and an inspector column on
// the right (the settings for that work, with its one primary action at the bottom). Below a certain width the
// inspector folds into a sheet, opened from a bar at the bottom of the canvas.

/// Width under which the inspector folds away.
private let workbenchCompactWidth: CGFloat = 820

extension EnvironmentValues {
    /// True in the narrow-window bar that stands in for the inspector, where only the actions fit.
    @Entry var workbenchCompact = false
    /// The width of the canvas, so a heading can leave out what does not fit beside its title.
    @Entry var canvasWidth: CGFloat = 1000
}

// MARK: - Liquid Glass, with the macOS 15 fallbacks

extension View {
    /// Glass buttons from macOS 26 (prominent ones tinted), bordered buttons before.
    @ViewBuilder
    func glassButtonStyle(prominent: Bool = false) -> some View {
        if #available(macOS 26, *) {
            // Plain glass is not tinted: red is kept for the one main action.
            if prominent { buttonStyle(.glassProminent) } else { buttonStyle(.glass).tint(nil) }
        } else {
            if prominent { buttonStyle(.borderedProminent) } else { buttonStyle(.bordered) }
        }
    }

    /// A floating element (status pills, the token drawer): Liquid Glass from macOS 26, a material before. Never
    /// for content: sheets, lists and the verification certificate stay solid.
    @ViewBuilder
    func floatingGlass(in shape: some Shape, tint: Color? = nil, interactive: Bool = false) -> some View {
        if #available(macOS 26, *) {
            glassEffect(Glass.regular.tint(tint).interactive(interactive), in: shape)
        } else {
            background(.regularMaterial, in: shape)
                .overlay(shape.stroke(Color.hairline.opacity(0.6)))
        }
    }

    /// Lets glass elements with the same namespace morph into each other as they appear and go (macOS 26).
    @ViewBuilder
    func glassMorphID(_ id: String, in namespace: Namespace.ID) -> some View {
        if #available(macOS 26, *) { glassEffectID(id, in: namespace) } else { self }
    }
}

/// Groups glass elements so they blend and morph together (macOS 26). A plain stack before.
struct GlassGroup<Content: View>: View {
    var spacing: CGFloat = 8
    @ViewBuilder var content: Content
    var body: some View {
        if #available(macOS 26, *) {
            GlassEffectContainer(spacing: spacing) { content }
        } else {
            content
        }
    }
}

struct Workbench<Canvas: View, Inspector: View, Footer: View>: View {
    @ViewBuilder var canvas: Canvas
    @ViewBuilder var inspector: Inspector
    @ViewBuilder var footer: Footer
    @State private var inspectorSheet = false

    var body: some View {
        GeometryReader { geo in
            let wide = geo.size.width >= workbenchCompactWidth
            let inspectorWidth = min(max(geo.size.width * 0.31, 300), 380)
            HStack(spacing: 0) {
                VStack(spacing: 0) {
                    canvas.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                        .environment(\.canvasWidth, wide ? geo.size.width - inspectorWidth - 1 : geo.size.width)
                        .modifier(CanvasFoot())
                    if !wide { compactBar }
                }
                .background(Color.canvas)
                if wide {
                    Rectangle().fill(Color.hairline).frame(width: 1).ignoresSafeArea(edges: .top)
                    InspectorColumn(inspector: { inspector }, footer: { footer })
                        .frame(width: inspectorWidth)
                }
            }
            .onChange(of: wide) { if wide { inspectorSheet = false } }
        }
        .sheet(isPresented: $inspectorSheet) {
            VStack(spacing: 0) {
                HStack {
                    Spacer()
                    Button(tr("common.done")) { inspectorSheet = false }.keyboardShortcut(.cancelAction)
                }
                .padding([.top, .horizontal], 14)
                InspectorColumn(inspector: { inspector }, footer: { footer })
            }
            .frame(width: 400, height: 620)
            .background(Color.inspector)
        }
    }

    /// The narrow-window stand-in for the inspector: the primary action stays one click away.
    private var compactBar: some View {
        HStack(spacing: 12) {
            Button {
                inspectorSheet = true
            } label: {
                Label(tr("layout.inspector.show"), systemImage: "sidebar.right")
            }
            .glassButtonStyle()
            .controlSize(.large)
            Spacer(minLength: 8)
            VStack(spacing: 8) { footer }
                .frame(maxWidth: 300)
                .environment(\.workbenchCompact, true)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .background(Color.inspector)
        .overlay(alignment: .top) { Rectangle().fill(Color.hairline).frame(height: 1) }
    }
}

/// The foot of the canvas: status as glass pills, only when something needs it, and under them the place of the mode
/// bar, centred on the canvas. From macOS 26 it is a safeAreaBar, so the canvas's scroll views run on underneath it,
/// their content inset to clear it, and their scroll edge effect extends to it (soft, so sheets and rows passing under
/// the glass stay visible). Before, a safe area inset.
private struct CanvasFoot: ViewModifier {
    func body(content: Content) -> some View {
        if #available(macOS 26, *) {
            content
                .safeAreaBar(edge: .bottom, spacing: 0) { foot }
                .scrollEdgeEffectStyle(.soft, for: .bottom)
        } else {
            content.safeAreaInset(edge: .bottom, spacing: 0) { foot }
        }
    }

    private var foot: some View {
        VStack(spacing: 0) {
            AttentionLine()
            ModeBarSlot()
        }
    }
}

extension Workbench where Footer == EmptyView {
    init(@ViewBuilder canvas: () -> Canvas, @ViewBuilder inspector: () -> Inspector) {
        self.init(canvas: canvas, inspector: inspector, footer: { EmptyView() })
    }
}

/// The inspector column: settings that scroll, and a footer pinned to the bottom for the primary action.
struct InspectorColumn<Inspector: View, Footer: View>: View {
    @ViewBuilder var inspector: Inspector
    @ViewBuilder var footer: Footer
    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) { inspector }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 18)
            }
            .scrollContentBackground(.hidden)
            if Footer.self != EmptyView.self {
                VStack(alignment: .leading, spacing: 14) { footer }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(20)
                    .overlay(alignment: .top) { Rectangle().fill(Color.hairline).frame(height: 1) }
            }
        }
        // The inspector's linen runs up under the toolbar, like the inspector of Pages or Preview, and the
        // toolbar's glass floats over it.
        .background(Color.inspector.ignoresSafeArea(edges: .top))
        .accessibilityElement(children: .contain)
        .accessibilityLabel(tr("layout.inspector"))
    }
}

/// One group of the inspector: a short title in the wool colour, its controls, and a hairline before the next.
struct InspectorSection<Content: View>: View {
    var title: String? = nil
    var divider = true
    @ViewBuilder var content: Content
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let title {
                Text(title).font(.subheadline.weight(.semibold)).foregroundStyle(Color.wool)
                    .accessibilityAddTraits(.isHeader)
            }
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 14)
        .overlay(alignment: .bottom) {
            if divider { Rectangle().fill(Color.hairline).frame(height: 1) }
        }
    }
}

/// A toggle with its explanation underneath, as the inspector shows every option.
struct OptionToggle: View {
    let title: String
    var hint: String? = nil
    @Binding var isOn: Bool
    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).foregroundStyle(Color.ink).fixedSize(horizontal: false, vertical: true)
                if let hint { Text(hint).font(.caption).foregroundStyle(Color.wool).fixedSize(horizontal: false, vertical: true) }
            }
            .accessibilityHidden(true)
            Spacer(minLength: 0)
            Toggle(title, isOn: $isOn)
                .labelsHidden()
                .toggleStyle(.switch)
                .controlSize(.small)
                .accessibilityHint(hint ?? "")
        }
    }
}

/// A hint under a picker.
struct Hint: View {
    let text: String
    var tone: Color = .wool
    init(_ text: String, tone: Color = .wool) { self.text = text; self.tone = tone }
    var body: some View {
        Text(text).font(.caption).foregroundStyle(tone).fixedSize(horizontal: false, vertical: true)
    }
}

/// The full-width primary action at the bottom of an inspector. Red, native, keyboard default.
struct PrimaryAction: View {
    let title: String
    var symbol: String? = nil
    var role: ButtonRole? = nil
    var tint: Color = .inkFill
    var isDefault = true
    let action: () -> Void
    var body: some View {
        Button(role: role, action: action) {
            Group {
                if let symbol { Label(title, systemImage: symbol) } else { Text(title) }
            }
            .font(.body.weight(.semibold))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 3)
        }
        .glassButtonStyle(prominent: true)
        .controlSize(.large)
        .tint(tint)
        .keyboardShortcut(isDefault ? .defaultAction : nil)
    }
}

/// A full-width secondary action under the primary one.
struct SecondaryAction: View {
    let title: String
    var symbol: String? = nil
    var role: ButtonRole? = nil
    let action: () -> Void
    var body: some View {
        Button(role: role, action: action) {
            Group {
                if let symbol { Label(title, systemImage: symbol) } else { Text(title) }
            }
            .frame(maxWidth: .infinity)
        }
        .glassButtonStyle()
        .controlSize(.large)
    }
}

// MARK: - Headings and stitched marks

/// The canvas heading: a small red stitched rhombus (the heart of the romb motif), the title in the brand serif,
/// a line of purpose under it, and the screen's own controls at the trailing end of the title line.
/// It has one height in every mode and language: the title line has a fixed height, the controls take width from
/// the title line only, and the subtitle area is as tall as the longest subtitle of any screen would be at this width.
/// So nothing below the heading moves when the mode changes.
struct CanvasHeading<Trailing: View>: View {
    let title: String
    var subtitle: String? = nil
    @ViewBuilder var trailing: Trailing
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            // The title line has one height (the controls are shorter than it and centred on it), and only the
            // title line shares its width with the controls, never the subtitle.
            HStack(alignment: .center, spacing: 12) {
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    // Centred on the capitals of the 26 pt serif.
                    StitchRhombus(cell: 4.2)
                        .alignmentGuide(.firstTextBaseline) { $0.height / 2 + 9 }
                    Text(title).font(.system(size: 26, weight: .medium, design: .serif)).foregroundStyle(Color.ink)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .accessibilityAddTraits(.isHeader)
                }
                Spacer(minLength: 0)
                trailing
            }
            .frame(height: 34)
            ZStack(alignment: .topLeading) {
                ForEach(Self.referenceSubtitles, id: \.self) { Text($0).hidden() }
                if let subtitle { Text(subtitle).foregroundStyle(Color.wool) }
            }
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityElement(children: .combine)
            .padding(.leading, StitchRhombus.width(cell: 4.2) + 10)
        }
    }
}

extension CanvasHeading {
    /// The subtitles of all screens: the heading reserves room for the longest of them.
    static var referenceSubtitles: [String] {
        ["sign.subtitle", "verify.subtitle", "history.subtitle", "sites.explain", "protect.subtitle", "shred.subtitle"].map { tr($0) }
    }
}

extension CanvasHeading where Trailing == EmptyView {
    init(title: String, subtitle: String? = nil) {
        self.init(title: title, subtitle: subtitle, trailing: { EmptyView() })
    }
}

/// Cross stitches from a grid (docs/brand.md): R red, G gold, L linen, `.` bare cloth. One X per cell, strokes
/// from 18% to 82% of the cell, 30% wide, round caps.
struct CrossStitch: View {
    let grid: [String]
    var cell: CGFloat = 4
    var red: Color = .stitch
    var gold: Color = .wax
    var linen: Color = .canvas

    static func size(_ grid: [String], cell: CGFloat) -> CGSize {
        CGSize(width: CGFloat(grid.map(\.count).max() ?? 0) * cell, height: CGFloat(grid.count) * cell)
    }

    var body: some View {
        Canvas { ctx, _ in
            let pad = cell * 0.18
            for (j, row) in grid.enumerated() {
                for (i, ch) in row.enumerated() where ch != "." {
                    let x = CGFloat(i) * cell, y = CGFloat(j) * cell
                    var p = Path()
                    p.move(to: CGPoint(x: x + pad, y: y + pad)); p.addLine(to: CGPoint(x: x + cell - pad, y: y + cell - pad))
                    p.move(to: CGPoint(x: x + cell - pad, y: y + pad)); p.addLine(to: CGPoint(x: x + pad, y: y + cell - pad))
                    let color: Color = ch == "R" ? red : (ch == "G" ? gold : linen)
                    ctx.stroke(p, with: .color(color), style: StrokeStyle(lineWidth: cell * 0.3, lineCap: .round))
                }
            }
        }
        .frame(width: Self.size(grid, cell: cell).width, height: Self.size(grid, cell: cell).height)
        .accessibilityHidden(true)
    }
}

/// The cross-stitch motifs of docs/brand.md, for the app's stitched details.
enum Motif {
    static let romb = ["...G...", "..G.G..", ".G.R.G.", "G.RRR.G", ".G.R.G.", "..G.G..", "...G..."]
    static let cross = [".G.", "GGG", ".G."]
}

/// The romb's red heart: the rhombus full stop of the brand, used as the heading marker.
struct StitchRhombus: View {
    var cell: CGFloat = 3.4
    var color: Color = .stitch
    static let grid = [".R.", "RRR", ".R."]
    static func width(cell: CGFloat) -> CGFloat { cell * 3 }
    var body: some View { CrossStitch(grid: Self.grid, cell: cell, red: color) }
}

/// A running stitch along a line or around a rectangle: short red dashes, like the stitches that join steps.
struct RunningStitchLine: View {
    var axis: Axis = .vertical
    var color: Color = .stitch
    var body: some View {
        Canvas { ctx, size in
            var p = Path()
            if axis == .vertical {
                p.move(to: CGPoint(x: size.width / 2, y: 0)); p.addLine(to: CGPoint(x: size.width / 2, y: size.height))
            } else {
                p.move(to: CGPoint(x: 0, y: size.height / 2)); p.addLine(to: CGPoint(x: size.width, y: size.height / 2))
            }
            ctx.stroke(p, with: .color(color), style: StrokeStyle(lineWidth: 1.6, lineCap: .round, dash: [4.5, 4]))
        }
        .accessibilityHidden(true)
    }
}

// MARK: - The linen surface (empty states and drop targets)

/// A large piece of linen with a running-stitch border and a cross at each corner, where documents are laid.
/// Not a dashed box: the stitches are the brand's, drawn in code from the same grid rules.
struct LinenSurface<Content: View>: View {
    var targeted = false
    @ViewBuilder var content: Content
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack(alignment: .leading) {
            Rectangle().fill(targeted ? Color.panel.opacity(0.7) : Color.panel)
            LinenWeave(color: .ink, strength: 0.55)
            StitchedFrame(color: targeted ? .wax : .stitch, corner: targeted ? .stitch : .wax)
            content.padding(.horizontal, 56).padding(.vertical, 40)
        }
        .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 6, style: .continuous).strokeBorder(Color.hairline))
        .animation(reduceMotion ? nil : .easeOut(duration: 0.15), value: targeted)
    }
}

/// The border of the linen surface, sewn like the edge of a cloth: a red running stitch, and inside it a dotted
/// row of gold cross stitches (the altiță border, `G.G.G.`), with a red cross motif at each corner.
struct StitchedFrame: View {
    var color: Color = .stitch
    var corner: Color = .wax
    var inset: CGFloat = 16
    var body: some View {
        Canvas { ctx, size in
            let cell: CGFloat = 4
            let motif = cell * 3
            let r = CGRect(origin: .zero, size: size).insetBy(dx: inset, dy: inset)
            let gap = motif / 2 + 5
            var lines = Path()
            lines.move(to: CGPoint(x: r.minX + gap, y: r.minY)); lines.addLine(to: CGPoint(x: r.maxX - gap, y: r.minY))
            lines.move(to: CGPoint(x: r.minX + gap, y: r.maxY)); lines.addLine(to: CGPoint(x: r.maxX - gap, y: r.maxY))
            lines.move(to: CGPoint(x: r.minX, y: r.minY + gap)); lines.addLine(to: CGPoint(x: r.minX, y: r.maxY - gap))
            lines.move(to: CGPoint(x: r.maxX, y: r.minY + gap)); lines.addLine(to: CGPoint(x: r.maxX, y: r.maxY - gap))
            ctx.stroke(lines, with: .color(color), style: StrokeStyle(lineWidth: 1.8, lineCap: .round, dash: [7, 5]))

            let pad = cell * 0.18
            func x(at c: CGPoint, into p: inout Path) {
                p.move(to: CGPoint(x: c.x - cell / 2 + pad, y: c.y - cell / 2 + pad)); p.addLine(to: CGPoint(x: c.x + cell / 2 - pad, y: c.y + cell / 2 - pad))
                p.move(to: CGPoint(x: c.x + cell / 2 - pad, y: c.y - cell / 2 + pad)); p.addLine(to: CGPoint(x: c.x - cell / 2 + pad, y: c.y + cell / 2 - pad))
            }
            // The dotted gold row, one stitch every two cells, 9 points inside the running stitch.
            let inner = r.insetBy(dx: 9, dy: 9)
            var dots = Path()
            let step = cell * 2
            var t = inner.minX + gap
            while t <= inner.maxX - gap { x(at: CGPoint(x: t, y: inner.minY), into: &dots); x(at: CGPoint(x: t, y: inner.maxY), into: &dots); t += step }
            t = inner.minY + gap
            while t <= inner.maxY - gap { x(at: CGPoint(x: inner.minX, y: t), into: &dots); x(at: CGPoint(x: inner.maxX, y: t), into: &dots); t += step }
            ctx.stroke(dots, with: .color(corner.opacity(0.85)), style: StrokeStyle(lineWidth: cell * 0.28, lineCap: .round))

            // The cross motif (.R. / RRR / .R.) at each corner.
            var crosses = Path()
            for c in [CGPoint(x: r.minX, y: r.minY), CGPoint(x: r.maxX, y: r.minY), CGPoint(x: r.minX, y: r.maxY), CGPoint(x: r.maxX, y: r.maxY)] {
                for (i, j) in [(0, -1), (-1, 0), (0, 0), (1, 0), (0, 1)] {
                    x(at: CGPoint(x: c.x + CGFloat(i) * cell, y: c.y + CGFloat(j) * cell), into: &crosses)
                }
            }
            ctx.stroke(crosses, with: .color(color), style: StrokeStyle(lineWidth: cell * 0.3, lineCap: .round))
            _ = motif
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// A text button in the embroidery red, for actions that sit inside a sentence or a short list.
struct InlineLinkStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .fontWeight(.medium)
            .foregroundStyle(Color.stitch.opacity(configuration.isPressed ? 0.7 : 1))
            .contentShape(Rectangle())
    }
}

extension ButtonStyle where Self == InlineLinkStyle {
    static var inlineLink: InlineLinkStyle { InlineLinkStyle() }
}

/// The empty state of a screen that starts from files: the linen surface with a romb, a short prompt and a button.
/// The whole surface takes dropped files.
struct FileDropSurface<Extra: View>: View {
    let title: String
    let message: String
    var buttonTitle: String = tr("layout.choose")
    var allowsMultiple = false
    /// Shows the token glyph instead of the romb, for the "connect your token" state.
    var showsToken = false
    let onFiles: ([URL]) -> Void
    @ViewBuilder var extra: Extra
    @State private var targeted = false

    var body: some View {
        LinenSurface(targeted: targeted) {
            VStack(alignment: .leading, spacing: 16) {
                if showsToken {
                    TokenGlyph().stroke(Color.ink, style: StrokeStyle(lineWidth: 1.6, lineJoin: .round)).frame(width: 46, height: 46)
                        .accessibilityHidden(true)
                } else {
                    CrossStitch(grid: Motif.romb, cell: 6)
                        .padding(.bottom, 4)
                }
                // Title and message take the room of the longest ones of any screen, so the motif, the text and the
                // button sit in the same place in every mode, and switching modes only swaps the words.
                ZStack(alignment: .topLeading) {
                    ForEach(Self.referenceTitles, id: \.self) { Text($0).hidden() }
                    Text(title).foregroundStyle(Color.ink)
                }
                .font(.system(size: 24, weight: .medium, design: .serif))
                .fixedSize(horizontal: false, vertical: true)
                ZStack(alignment: .topLeading) {
                    ForEach(Self.referenceMessages, id: \.self) { Text($0).hidden() }
                    Text(message).foregroundStyle(Color.wool)
                }
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: 420, alignment: .leading)
                HStack(spacing: 12) {
                    Button(buttonTitle) {
                        let urls = Panels.open(multiple: allowsMultiple)
                        if !urls.isEmpty { onFiles(urls) }
                    }
                    // Bordered, not glass: this sits on the cloth, as content, not floating above it.
                    .buttonStyle(.bordered)
                    .controlSize(.large)
                    extra
                }
                .padding(.top, 4)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .dropDestination(for: URL.self) { urls, _ in
            let files = urls.filter(\.isFileURL)
            guard !files.isEmpty else { return false }
            onFiles(allowsMultiple ? files : [files[0]])
            return true
        } isTargeted: { targeted = $0 }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(title)
    }
}

extension FileDropSurface {
    /// The titles and messages of every screen's empty cloth.
    static var referenceTitles: [String] {
        ["layout.sign.dropTitle", "token.empty.title", "layout.verify.dropTitle", "layout.protect.dropEncrypt", "layout.protect.dropDecrypt", "layout.shred.dropTitle"].map { tr($0) }
    }
    static var referenceMessages: [String] {
        ["layout.sign.dropBody", "layout.sign.connectBody", "layout.verify.dropBody", "layout.protect.dropEncrypt.body", "layout.protect.dropDecrypt.body", "layout.shred.dropBody"].map { tr($0) }
    }
}

extension FileDropSurface where Extra == EmptyView {
    init(title: String, message: String, buttonTitle: String = tr("layout.choose"), allowsMultiple: Bool = false, showsToken: Bool = false, onFiles: @escaping ([URL]) -> Void) {
        self.init(title: title, message: message, buttonTitle: buttonTitle, allowsMultiple: allowsMultiple, showsToken: showsToken, onFiles: onFiles, extra: { EmptyView() })
    }
}

// MARK: - Paper

/// A sheet of paper: light linen, a hairline edge, a folded top corner and the faintest lift off the canvas.
struct PaperSheet<Content: View>: View {
    var padding: CGFloat = 14
    var selected = false
    @ViewBuilder var content: Content
    var body: some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.panel, in: DogEared(fold: 12))
            .overlay(DogEared(fold: 12).stroke(selected ? Color.stitch : Color.hairline, lineWidth: selected ? 1.5 : 1))
            .overlay(alignment: .topTrailing) {
                // The fold itself.
                Path { p in
                    p.move(to: CGPoint(x: 0, y: 0)); p.addLine(to: CGPoint(x: 0, y: 12)); p.addLine(to: CGPoint(x: 12, y: 12)); p.closeSubpath()
                }
                .fill(Color.hairline)
                .frame(width: 12, height: 12)
                .accessibilityHidden(true)
            }
            .shadow(color: Brand.cardShadow.opacity(0.07), radius: 1.5, y: 1)
    }
}

/// A rectangle with its top right corner folded over.
struct DogEared: InsettableShape {
    var fold: CGFloat
    var inset: CGFloat = 0
    func path(in rect: CGRect) -> Path {
        let r = rect.insetBy(dx: inset, dy: inset)
        let f = max(fold - inset, 0)
        var p = Path()
        p.move(to: CGPoint(x: r.minX + 3, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX - f, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.minY + f))
        p.addLine(to: CGPoint(x: r.maxX, y: r.maxY - 3))
        p.addQuadCurve(to: CGPoint(x: r.maxX - 3, y: r.maxY), control: CGPoint(x: r.maxX, y: r.maxY))
        p.addLine(to: CGPoint(x: r.minX + 3, y: r.maxY))
        p.addQuadCurve(to: CGPoint(x: r.minX, y: r.maxY - 3), control: CGPoint(x: r.minX, y: r.maxY))
        p.addLine(to: CGPoint(x: r.minX, y: r.minY + 3))
        p.addQuadCurve(to: CGPoint(x: r.minX + 3, y: r.minY), control: CGPoint(x: r.minX, y: r.minY))
        p.closeSubpath()
        return p
    }
    func inset(by amount: CGFloat) -> DogEared { var s = self; s.inset += amount; return s }
}

/// The first page of a PDF as a small sheet, or the file's own icon for anything else.
struct FileThumbnail: View {
    let url: URL
    var width: CGFloat = 46
    @State private var image: NSImage?
    private var height: CGFloat { width * 1.3 }

    var body: some View {
        Group {
            if let image {
                Image(nsImage: image).resizable().interpolation(.high).aspectRatio(contentMode: .fit)
                    .background(Color.white)
                    .overlay(Rectangle().strokeBorder(Color.hairline))
                    .shadow(color: Brand.cardShadow.opacity(0.12), radius: 1, y: 1)
            } else {
                Image(nsImage: NSWorkspace.shared.icon(forFile: url.path)).resizable().aspectRatio(contentMode: .fit).padding(2)
            }
        }
        .frame(width: width, height: height)
        .task(id: url) { image = await ThumbnailCache.shared.image(for: url, width: width * (width > 100 ? 3 : 2)) }
        .accessibilityHidden(true)
    }
}

@MainActor
final class ThumbnailCache {
    static let shared = ThumbnailCache()
    private var images: [String: NSImage] = [:]

    func image(for url: URL, width: CGFloat) async -> NSImage? {
        guard url.pathExtension.lowercased() == "pdf" else { return nil }
        let key = "\(url.path)#\(Int(width))#\((try? url.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate)?.timeIntervalSince1970 ?? 0)"
        if let hit = images[key] { return hit }
        let size = CGSize(width: width, height: width * 1.3)
        let made: NSImage? = await Task.detached(priority: .utility) {
            guard let doc = PDFDocument(url: url), !doc.isLocked, let page = doc.page(at: 0) else { return nil }
            return page.thumbnail(of: size, for: .mediaBox)
        }.value
        if let made { images[key] = made }
        return made
    }
}

/// A short format label on a sheet, such as PDF or XML.
struct FormatChip: View {
    let text: String
    var tone: Color = .wool
    var body: some View {
        Text(text)
            .font(.caption2.weight(.semibold))
            .foregroundStyle(tone)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .overlay(Capsule().strokeBorder(tone.opacity(0.45)))
    }
}

/// A file as a sheet of paper on the canvas: its first page, name, size, format and what will happen to it.
struct FileSheet<Status: View>: View {
    let url: URL
    var selected = false
    var onRemove: (() -> Void)? = nil
    @ViewBuilder var status: Status

    var body: some View {
        PaperSheet(padding: 12, selected: selected) {
            HStack(alignment: .center, spacing: 14) {
                FileThumbnail(url: url)
                VStack(alignment: .leading, spacing: 5) {
                    Text(url.lastPathComponent).font(.body.weight(.medium)).foregroundStyle(Color.ink).lineLimit(2).truncationMode(.middle)
                    HStack(spacing: 8) {
                        FormatChip(text: url.pathExtension.isEmpty ? tr("layout.file") : url.pathExtension.uppercased())
                        Text(Formatters.fileSize(url)).font(.caption).foregroundStyle(Color.wool).monospacedDigit()
                    }
                    status
                }
                Spacer(minLength: 8)
                if let onRemove {
                    Button(action: onRemove) {
                        Image(systemName: "xmark").font(.system(size: 11, weight: .semibold)).frame(width: 24, height: 24).contentShape(Rectangle())
                    }
                    .buttonStyle(.borderless)
                    .foregroundStyle(Color.wool)
                    .help(tr("layout.remove"))
                    .accessibilityLabel(tr("layout.remove.file", url.lastPathComponent))
                }
            }
        }
        // A sheet keeps a paper-like proportion on wide windows instead of stretching across.
        .frame(maxWidth: 760, alignment: .leading)
        .accessibilityElement(children: .contain)
    }
}

extension FileSheet where Status == EmptyView {
    init(url: URL, selected: Bool = false, onRemove: (() -> Void)? = nil) {
        self.init(url: url, selected: selected, onRemove: onRemove, status: { EmptyView() })
    }
}

/// One line on a sheet that says what happens to the file, with a small icon.
struct SheetStatus: View {
    let text: String
    var symbol: String
    var tone: Color = .wool
    var body: some View {
        Label { Text(text).fixedSize(horizontal: false, vertical: true) } icon: { Image(systemName: symbol).foregroundStyle(tone) }
            .font(.caption)
            .foregroundStyle(tone == .wool ? Color.wool : tone)
    }
}

// MARK: - Verdicts

/// A large verdict: an icon, a serif title and the detail. The colour never carries the meaning alone.
struct Verdict: View {
    let symbol: String
    let color: Color
    let title: String
    let detail: String
    var size: CGFloat = 20
    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: symbol).font(.system(size: size * 1.5)).foregroundStyle(color).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.system(size: size, weight: .medium, design: .serif)).foregroundStyle(Color.ink)
                Text(detail).foregroundStyle(Color.wool).fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
    }
}

// MARK: - The quiet status line

/// Status that used to sit at the foot of a sidebar, now floating glass pills at the foot of the canvas, shown
/// only when something needs attention: signing in progress, an update, the website link in trouble, website
/// problems not yet seen. They share one glass group, so they morph into each other as they come and go.
struct AttentionLine: View {
    @Environment(AppModel.self) private var model
    @Environment(BrowserLinkController.self) private var link
    @Environment(UpdateController.self) private var updates
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Namespace private var glass

    private var linkProblem: String? {
        guard model.section != .websites else { return nil }
        switch link.status {
        case .needsTrust: return tr("link.state.untrusted")
        case .portBusy: return tr("link.state.busy")
        case .failed: return tr("link.state.failed")
        default: break
        }
        let n = link.unseenProblems
        guard n > 0 else { return nil }
        if n == 1 { return tr("layout.attention.problems.one") }
        return tr(n % 100 == 0 || n % 100 >= 20 ? "layout.attention.problems.many" : "layout.attention.problems", n)
    }

    /// Signing in the background of a screen other than Sign (a counter-signature in Verify, for example).
    private var signing: SigningStep? { model.section == .sign ? nil : model.signStep }

    var body: some View {
        let showUpdate = updates.bannerVisible && updates.title != nil
        let any = signing != nil || showUpdate || linkProblem != nil
        GlassGroup(spacing: 10) {
            HStack(spacing: 10) {
                if let step = signing {
                    pill(id: "progress") {
                        ProgressView().controlSize(.small)
                        Text(tr("step.\(step.rawValue)")).font(.callout).foregroundStyle(Color.ink).lineLimit(1)
                    }
                }
                if showUpdate, let title = updates.title {
                    pill(id: "update") {
                        Image(systemName: "arrow.down.circle.fill").foregroundStyle(Color.ink).accessibilityHidden(true)
                        Text(updates.systemNote.map { "\(title). \($0)" } ?? title).font(.callout).foregroundStyle(Color.ink).lineLimit(2)
                        Button(tr("update.download")) { updates.openDownload() }.buttonStyle(.inlineLink).help(updates.notes ?? title)
                        Button { updates.dismissBanner() } label: { Image(systemName: "xmark").font(.system(size: 9, weight: .bold)) }
                            .buttonStyle(.borderless)
                            .foregroundStyle(Color.wool)
                            .help(tr("layout.dismiss"))
                            .accessibilityLabel(tr("layout.dismiss"))
                    }
                }
                if let linkProblem {
                    let problems = link.unseenProblems > 0 && link.status == .on
                    pill(id: "link") {
                        Image(systemName: problems ? "exclamationmark.bubble.fill" : "exclamationmark.triangle.fill")
                            .foregroundStyle(problems ? Color.danger : Color.caution).accessibilityHidden(true)
                        Text(linkProblem).font(.callout).foregroundStyle(Color.ink).lineLimit(2)
                        Button(tr("layout.attention.openSites")) { model.section = .websites }.buttonStyle(.inlineLink)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, any ? 28 : 0)
        .padding(.bottom, any ? 14 : 0)
        .animation(reduceMotion ? nil : .snappy(duration: 0.3), value: signing)
        .animation(reduceMotion ? nil : .snappy(duration: 0.3), value: showUpdate)
        .animation(reduceMotion ? nil : .snappy(duration: 0.3), value: linkProblem)
    }

    private func pill<Content: View>(id: String, @ViewBuilder content: () -> Content) -> some View {
        HStack(spacing: 10) { content() }
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .floatingGlass(in: Capsule())
            .glassMorphID(id, in: glass)
            // Its parts stay separate for VoiceOver: combined, the update pill read as one button that downloaded,
            // and its close button, like the link pill's "open Websites", could not be reached at all.
            .accessibilityElement(children: .contain)
    }
}
