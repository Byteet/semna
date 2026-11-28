import SemnaCore
import SwiftUI

/// The connected token as a physical object: a charcoal card with a fine linen weave, and one embroidered band
/// down its left edge, like the shoulder band (altiță) of an ie. Everything is drawn as vectors, so it stays crisp
/// at any size. The only expressive surface in the app.
struct TokenCard: View {
    let token: TokenSnapshot
    let certificate: Certificate?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// 0 to 1: how much of the band and the validity line is sewn. Animated once when the token connects.
    @State private var sewn: Double = 0
    @State private var sheen: CGFloat?

    static let corner: CGFloat = 20
    static let bandWidth: CGFloat = 52

    private var shape: RoundedRectangle { RoundedRectangle(cornerRadius: Self.corner, style: .continuous) }
    private var daysLeft: Int { certificate?.daysUntilExpiry() ?? 0 }
    private var expired: Bool { certificate?.isExpired ?? false }
    private var urgent: Bool { expired || (certificate != nil && daysLeft < 30) }

    var body: some View {
        ZStack(alignment: .topLeading) {
            shape.fill(LinearGradient(colors: [Brand.charcoalLift, Brand.charcoal], startPoint: .top, endPoint: .bottom))
            LinenWeave(color: Brand.linen, strength: 1).clipShape(shape)
            HStack(spacing: 0) {
                EmbroideredBand(progress: sewn)
                    .frame(width: Self.bandWidth)
                content.padding(.leading, 24).padding(.trailing, 24).padding(.vertical, 22)
            }
            .clipShape(shape)
            if let x = sheen {
                // A soft diagonal light that follows the pointer.
                LinearGradient(stops: [.init(color: .clear, location: 0), .init(color: .white.opacity(0.06), location: 0.5), .init(color: .clear, location: 1)],
                               startPoint: UnitPoint(x: x - 0.25, y: 0), endPoint: UnitPoint(x: x + 0.25, y: 1))
                    .clipShape(shape)
                    .allowsHitTesting(false)
                    .transition(.opacity)
            }
        }
        .overlay(shape.strokeBorder(Brand.cardEdge))
        .frame(maxWidth: 580, minHeight: 250)
        .fixedSize(horizontal: false, vertical: true)
        .shadow(color: Brand.cardShadow.opacity(0.28), radius: 18, y: 10)
        .onContinuousHover { phase in
            withAnimation(.easeOut(duration: 0.25)) {
                if case .active(let p) = phase { sheen = p.x / 580 } else { sheen = nil }
            }
        }
        .task(id: token.id) {
            // Sews in when a token connects. With Reduce Motion it is simply there.
            if reduceMotion { sewn = 1; return }
            sewn = 0
            withAnimation(.easeOut(duration: 0.6)) { sewn = 1 }
        }
        .accessibilityElement(children: .combine)
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .center, spacing: 10) {
                TokenGlyph().stroke(Brand.linen.opacity(0.85), style: StrokeStyle(lineWidth: 1.4, lineJoin: .round))
                    .frame(width: 24, height: 24)
                VStack(alignment: .leading, spacing: 2) {
                    Text(token.model.isEmpty ? token.label : token.model)
                        .font(.callout.weight(.medium)).foregroundStyle(Brand.linen).lineLimit(1)
                    ConnectionDot(locked: token.pinLocked, animated: !reduceMotion)
                }
                Spacer(minLength: 12)
                if let certificate {
                    Text(certificate.isQualified ? "\(certificate.issuerShortName) · \(tr("card.qualified"))" : certificate.issuerShortName)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(Brand.gold)
                        .lineLimit(1)
                        .truncationMode(.middle)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Brand.linen.opacity(0.06), in: Capsule())
                        .overlay(Capsule().strokeBorder(Brand.gold.opacity(0.45), lineWidth: 0.8))
                }
            }
            Spacer(minLength: 26)
            Text(certificate?.displayName ?? token.label)
                .font(.system(size: 30, weight: .medium, design: .serif))
                .foregroundStyle(Brand.linen)
                .lineLimit(1)
                .truncationMode(.tail)
                .minimumScaleFactor(0.75)
            if let org = certificate?.subject.organization {
                Text(org).foregroundStyle(Brand.linen.opacity(0.68)).lineLimit(1).truncationMode(.tail).padding(.top, 3)
            }
            Spacer(minLength: 26)
            if let certificate {
                HStack(alignment: .lastTextBaseline) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(tr("token.validUntil")).font(.caption).foregroundStyle(Brand.linen.opacity(0.62))
                        Text(Formatters.date(certificate.notAfter)).foregroundStyle(Brand.linen)
                    }
                    Spacer()
                    Text(expired ? tr("token.expired") : tr("token.daysLeft", daysLeft))
                        .font(.callout.weight(.semibold))
                        .foregroundStyle(urgent ? Brand.redOnCharcoal : Brand.gold)
                        .monospacedDigit()
                }
                StitchedLine(remaining: certificate.remainingFraction(), urgent: urgent, expired: expired, progress: sewn)
                    .frame(height: 8)
                    .padding(.top, 12)
                    .accessibilityHidden(true)
            }
        }
    }
}

/// A USB token seen from above: the body, its connector, the contacts and the keyring hole.
struct TokenGlyph: Shape {
    func path(in r: CGRect) -> Path {
        let u = min(r.width, r.height) / 24
        var p = Path()
        p.addRoundedRect(in: CGRect(x: r.minX + 7 * u, y: r.minY + 6 * u, width: 15 * u, height: 12 * u), cornerSize: CGSize(width: 3.5 * u, height: 3.5 * u))
        p.addRoundedRect(in: CGRect(x: r.minX + 1.5 * u, y: r.minY + 8.5 * u, width: 5.5 * u, height: 7 * u), cornerSize: CGSize(width: 0.8 * u, height: 0.8 * u))
        p.move(to: CGPoint(x: r.minX + 3.2 * u, y: r.minY + 10.8 * u)); p.addLine(to: CGPoint(x: r.minX + 4.6 * u, y: r.minY + 10.8 * u))
        p.move(to: CGPoint(x: r.minX + 3.2 * u, y: r.minY + 13.2 * u)); p.addLine(to: CGPoint(x: r.minX + 4.6 * u, y: r.minY + 13.2 * u))
        p.addEllipse(in: CGRect(x: r.minX + 16.5 * u, y: r.minY + 10.2 * u, width: 3.6 * u, height: 3.6 * u))
        return p
    }
}

/// "Connected", with a dot that breathes gently, or "PIN locked" in red.
private struct ConnectionDot: View {
    let locked: Bool
    let animated: Bool
    @State private var pulse = false
    private var color: Color { locked ? Brand.redOnCharcoal : Color(red: 0.36, green: 0.80, blue: 0.53) }
    var body: some View {
        HStack(spacing: 6) {
            ZStack {
                Circle().fill(color.opacity(0.45)).frame(width: 7, height: 7)
                    .scaleEffect(pulse ? 2.3 : 1).opacity(pulse ? 0 : 0.8)
                Circle().fill(color).frame(width: 7, height: 7)
            }
            .frame(width: 10, height: 10)
            Text(locked ? tr("status.locked") : tr("status.connected")).font(.caption).foregroundStyle(Brand.linen.opacity(0.72))
        }
        .onAppear {
            guard animated, !locked else { return }
            withAnimation(.easeOut(duration: 1.8).repeatForever(autoreverses: false)) { pulse = true }
        }
    }
}

/// A fine woven texture: faint warp and weft threads of slightly uneven weight, from a fixed seed so it never
/// shimmers between redraws.
struct LinenWeave: View {
    let color: Color
    var strength: Double = 1
    var body: some View {
        Canvas { ctx, size in
            var seed: UInt64 = 0x5EAA
            func next() -> Double {
                seed = seed &* 6364136223846793005 &+ 1442695040888963407
                return Double(seed >> 33) / Double(1 << 31)
            }
            var y: CGFloat = 0
            while y < size.height {
                let a = (0.018 + next() * 0.03) * strength
                ctx.fill(Path(CGRect(x: 0, y: y, width: size.width, height: 0.6)), with: .color(color.opacity(a)))
                y += 1.6 + CGFloat(next()) * 0.8
            }
            var x: CGFloat = 0
            while x < size.width {
                let a = (0.012 + next() * 0.022) * strength
                ctx.fill(Path(CGRect(x: x, y: 0, width: 0.6, height: size.height)), with: .color(color.opacity(a)))
                x += 1.7 + CGFloat(next()) * 0.9
            }
            // Slubs: the small thicker spots real linen has.
            for _ in 0..<Int(size.width * size.height / 900) {
                let r = CGRect(x: next() * size.width, y: next() * size.height, width: 2 + next() * 5, height: 0.9)
                ctx.fill(Path(r), with: .color(color.opacity(0.05 * strength)))
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// The embroidered band: a strip of linen with cross-stitch rhombi and eight-point stars in red, with gold
/// accents, on an 11-stitch grid, between two running borders.
struct EmbroideredBand: View, Animatable {
    var progress: Double
    var muted = false
    var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    enum Thread { case red, gold }
    static let columns = 11
    static let period = 12

    /// Which thread, if any, sits in a cell. `row` counts from the top of the band.
    static func thread(column c: Int, row r: Int) -> Thread? {
        if c == 0 || c == columns - 1 { return r % 2 == 0 ? .red : nil }
        if c == 1 || c == columns - 2 { return nil }
        let m = r % period, motif = r / period
        guard m <= 10 else { return nil }
        let dx = abs(c - columns / 2), dy = abs(m - 5)
        if dx == 0, dy == 5 { return .red }
        if motif % 2 == 0 {
            // Rhombus with a gold heart.
            if dx + dy == 3 { return .red }
            if dx + dy == 1 { return .gold }
            return nil
        }
        // Eight-point star with gold tips between its arms.
        if dx == 0, dy == 0 { return .gold }
        if dx == dy, dx <= 2 { return .red }
        if (dx == 0 && dy <= 3) || (dy == 0 && dx <= 3) { return .red }
        if dx == 3, dy == 3 { return .gold }
        return nil
    }

    var body: some View {
        Canvas { ctx, size in
            let cell = size.width / CGFloat(Self.columns + 1)
            ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .color(muted ? Color.ink.opacity(0.035) : Brand.linen.opacity(0.94)))
            if !muted {
                // The band's own weave, so the stitches sit on cloth rather than on paper.
                var y: CGFloat = 0
                while y < size.height {
                    ctx.fill(Path(CGRect(x: 0, y: y, width: size.width, height: 0.5)), with: .color(Brand.wool.opacity(0.07)))
                    y += cell / 2
                }
            }
            let rows = Int(size.height / cell) + 1
            let total = rows * Self.columns
            let visible = Int((Double(total) * progress).rounded(.up))
            let inset = cell * 0.2
            var index = 0
            for r in 0..<rows {
                for c in 0..<Self.columns {
                    defer { index += 1 }
                    guard index < visible, let thread = Self.thread(column: c, row: r) else { continue }
                    let rect = CGRect(x: cell * (CGFloat(c) + 0.5), y: cell * CGFloat(r), width: cell, height: cell).insetBy(dx: inset, dy: inset)
                    var x = Path()
                    x.move(to: CGPoint(x: rect.minX, y: rect.minY)); x.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
                    x.move(to: CGPoint(x: rect.maxX, y: rect.minY)); x.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
                    let color: Color = muted ? Color.ink.opacity(0.14) : (thread == .red ? Brand.red : Brand.goldOnLinen)
                    ctx.stroke(x, with: .color(color), style: StrokeStyle(lineWidth: cell * 0.24, lineCap: .round))
                }
            }
            // A soft shadow where the band meets the card.
            ctx.fill(Path(CGRect(x: size.width - 1, y: 0, width: 1, height: size.height)), with: .color(.black.opacity(muted ? 0 : 0.25)))
        }
        .accessibilityHidden(true)
    }
}

/// Validity as a running stitch: the part still ahead is sewn in gold (red under 30 days), the part used up is faint.
/// An expired certificate has no gold left, and its stitches are crossed out in red.
struct StitchedLine: View, Animatable {
    let remaining: Double
    let urgent: Bool
    let expired: Bool
    var progress: Double
    var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    var body: some View {
        Canvas { ctx, size in
            let pitch: CGFloat = 9, length: CGFloat = 5.5
            let count = max(Int((size.width + pitch - length) / pitch), 1)
            let sewnCount = expired ? 0 : max(Int((Double(count) * remaining).rounded()), remaining > 0 ? 1 : 0)
            let shown = Int((Double(count) * progress).rounded(.up))
            let y = size.height / 2
            for i in 0..<count {
                let x = CGFloat(i) * pitch
                var p = Path()
                p.move(to: CGPoint(x: x, y: y)); p.addLine(to: CGPoint(x: x + length, y: y))
                let live = i < sewnCount && i < shown
                let color: Color = live ? (urgent ? Brand.redOnCharcoal : Brand.gold) : Brand.linen.opacity(0.16)
                ctx.stroke(p, with: .color(color), style: StrokeStyle(lineWidth: live ? 2 : 1.4, lineCap: .round))
                if expired, i < shown, i % 3 == 1 {
                    var cross = Path()
                    cross.move(to: CGPoint(x: x + 0.5, y: y - 2.5)); cross.addLine(to: CGPoint(x: x + length - 0.5, y: y + 2.5))
                    ctx.stroke(cross, with: .color(Brand.redOnCharcoal.opacity(0.8)), style: StrokeStyle(lineWidth: 1.2, lineCap: .round))
                }
            }
        }
    }
}

/// The empty state: the card's outline with a faint band, waiting for a token.
struct TokenCardPlaceholder<Content: View>: View {
    @ViewBuilder var content: Content
    private var shape: RoundedRectangle { RoundedRectangle(cornerRadius: TokenCard.corner, style: .continuous) }
    var body: some View {
        HStack(spacing: 0) {
            EmbroideredBand(progress: 1, muted: true).frame(width: TokenCard.bandWidth)
            content.frame(maxWidth: .infinity).padding(36)
        }
        .clipShape(shape)
        .background(Color.panel, in: shape)
        .overlay(shape.strokeBorder(Color.hairline, style: StrokeStyle(lineWidth: 1.5, dash: [7, 6])))
        .frame(maxWidth: 580)
    }
}

/// The certificate the card shows, when the token holds more than one that can sign.
struct CertificateChooser: View {
    let certificates: [Certificate]
    @Binding var selection: Data?
    var body: some View {
        HStack(spacing: 8) {
            Text(tr("card.choose")).font(.callout).foregroundStyle(.secondary)
            ForEach(certificates, id: \.id) { c in
                let on = c.der == selection
                Button { selection = c.der } label: {
                    HStack(spacing: 5) {
                        if on { Image(systemName: "checkmark").font(.caption2.weight(.bold)) }
                        Text(c.displayName).lineLimit(1).truncationMode(.tail).frame(maxWidth: 220, alignment: .leading).fixedSize(horizontal: true, vertical: false)
                        // The expiry date tells two certificates of the same person apart.
                        Text(c.notAfter.formatted(Date.FormatStyle(date: .numeric, time: .omitted).locale(Lang.current.locale)))
                            .foregroundStyle(on ? .white.opacity(0.8) : .secondary).monospacedDigit().lineLimit(1).fixedSize()
                    }
                    .font(.callout)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .foregroundStyle(on ? Color.white : Color.primary)
                    .background(on ? Color.inkFill : Color.panel, in: Capsule())
                    .overlay(Capsule().strokeBorder(on ? Color.clear : Color.hairline))
                    .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(on ? .isSelected : [])
            }
            Spacer(minLength: 0)
        }
    }
}
