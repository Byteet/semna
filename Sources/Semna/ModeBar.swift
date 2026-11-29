import SwiftUI

/// The four modes, Semnează, Verifică, Istoric, Site-uri, as a floating bar at the foot of the canvas, the way a
/// macOS 26 tab bar floats over content. A tool screen (Encrypt, Secure delete) leaves no mode selected.
///
/// Built as "Applying Liquid Glass to custom views" describes: the bar is one capsule of interactive regular glass,
/// the selected mode a second, lightly tinted glass capsule, both in one GlassEffectContainer; the selection slides
/// to the mode chosen. Before macOS 26 the bar is a material capsule with a plain highlight.
/// When the titles do not fit, the bar shows icons only (LabelStyle.iconOnly keeps the titles for VoiceOver).
///
/// Every screen has its own Workbench, so the bar is not drawn there: the Workbench only keeps its place
/// (ModeBarSlot) and the root view draws one bar over that place. One bar for all screens is what lets the selection
/// morph when the screen changes, instead of a new bar appearing with each screen.
struct ModeBar: View {
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Namespace private var glass

    var body: some View {
        ViewThatFits(in: .horizontal) {
            bar(compact: false).labelStyle(.titleAndIcon)
            bar(compact: true).labelStyle(.iconOnly)
        }
        // The titles go once the bar would fill most of the canvas, not only once it would no longer fit.
        .padding(.horizontal, 56)
        .frame(maxWidth: .infinity)
        .animation(reduceMotion ? nil : .smooth(duration: 0.35), value: model.section)
    }

    /// ViewThatFits builds both bars, so each keeps its own geometry identities.
    private func bar(compact: Bool) -> some View {
        let current = AppSection.modes.first { $0 == model.section }
        return GlassGroup(spacing: 4) {
            HStack(spacing: 2) {
                ForEach(Array(AppSection.modes.enumerated()), id: \.element) { index, mode in
                    item(mode, shortcut: index + 1)
                        .matchedGeometryEffect(id: geometryID(mode, compact), in: glass, isSource: true)
                }
            }
            // One selection capsule that follows the selected mode, so it slides from mode to mode.
            .background {
                if let current {
                    selection.matchedGeometryEffect(id: geometryID(current, compact), in: glass, isSource: false)
                }
            }
            .padding(4)
            .floatingGlass(in: Capsule(), interactive: true)
        }
        .fixedSize()
        .tint(Color.stitch)
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isTabBar)
        .accessibilityLabel(tr("layout.modes"))
    }

    private func geometryID(_ mode: AppSection, _ compact: Bool) -> String { "\(compact ? "compact" : "full").\(mode.rawValue)" }

    private func item(_ mode: AppSection, shortcut: Int) -> some View {
        let selected = model.section == mode
        return Button {
            model.section = mode
        } label: {
            Label(mode.title, systemImage: mode.symbol)
                .font(.system(size: 13, weight: .medium))
                // Hierarchical styles, so the glass renders them vibrant over whatever passes underneath.
                .foregroundStyle(selected ? AnyShapeStyle(.tint) : AnyShapeStyle(.primary))
                .padding(.horizontal, 14)
                .frame(minWidth: 40, minHeight: 32)
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .help(tr("layout.modes.item.help", mode.title, shortcut))
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityHint(tr("layout.modes.item.hint", shortcut))
    }

    /// The selected mode's droplet: glass with a trace of the brand red (macOS 26), a plain tint before. Its
    /// glassEffectID and glassEffectTransition let it materialise and go as a mode is selected or a tool screen
    /// leaves none selected.
    @ViewBuilder
    private var selection: some View {
        if #available(macOS 26, *) {
            Capsule()
                .fill(.clear)
                .glassEffect(.regular.tint(Color.stitch.opacity(0.14)).interactive(), in: Capsule())
                .glassEffectID("selection", in: glass)
                .glassEffectTransition(.materialize)
        } else {
            Capsule().fill(Color.stitch.opacity(0.12))
        }
    }
}

/// The bar's height: an item (32) and the bar's padding (4 + 4).
private let modeBarHeight: CGFloat = 40

/// Where the mode bar goes in a Workbench: the foot of the canvas, a comfortable distance above the window edge.
struct ModeBarSlot: View {
    var body: some View {
        Color.clear
            .frame(height: modeBarHeight)
            .anchorPreference(key: ModeBarSlotKey.self, value: .bounds) { $0 }
            .padding(.bottom, 16)
            .accessibilityHidden(true)
    }
}

struct ModeBarSlotKey: PreferenceKey {
    static let defaultValue: Anchor<CGRect>? = nil
    static func reduce(value: inout Anchor<CGRect>?, nextValue: () -> Anchor<CGRect>?) { value = value ?? nextValue() }
}

extension View {
    /// Draws the one mode bar over the place the current screen's Workbench keeps for it.
    func modeBarOverlay() -> some View {
        overlayPreferenceValue(ModeBarSlotKey.self) { slot in
            GeometryReader { geo in
                if let slot {
                    let rect = geo[slot]
                    ModeBar()
                        .frame(width: rect.width, height: rect.height)
                        .position(x: rect.midX, y: rect.midY)
                }
            }
        }
    }
}
