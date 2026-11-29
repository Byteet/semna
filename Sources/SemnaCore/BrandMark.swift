import CoreGraphics
import Foundation

/// The Semna mark: a crimson thread that starts at a stitched rhombus, runs as a handwritten signature (a tall
/// loop, then a small loop) and passes through the eye of a gold needle, on a linen plate (palette "Ie",
/// docs/brand.md).
///
/// One geometry for everything: the app icon (scripts/make-icon.swift renders Resources/AppIcon.icns from it),
/// the in-app mark (SemnaMark in Theme.swift) and the website (website/scripts/gen-brand.mjs holds the same
/// numbers). Coordinates live in a 1024 unit grid with y pointing down; the plate spans 100...924.
///
/// Usage: `BrandMark.draw(in: cgContext, rect: r, style: .tile)`. The context must be y-down (SwiftUI's
/// `GraphicsContext.withCGContext` is; flip a bitmap context first). Below 40 points the default picks the
/// simplified mark (`detail: false`): a thicker thread with one loop, a solid rhombus, no weave.
public enum BrandMark {
    public enum Style {
        /// The full app icon: linen plate with depth, fine weave and shadows. For the .icns.
        case icon
        /// Flat linen plate with the mark and a hairline edge, for toolbars and headers on light or dark grounds.
        case tile
        /// The thread and needle alone, no plate. Needs a light ground (the red thread is too dark on charcoal).
        case glyph
    }

    /// Brand colours (sRGB).
    public enum Palette {
        public static let linen = rgb(0xF3EEE4)
        public static let red = rgb(0xA3262A)
        public static let redHi = rgb(0xC9474D)
        public static let gold = rgb(0xC99A2E)
        public static let goldHi = rgb(0xEBCB72)
        public static let goldLo = rgb(0xA97D1C)
        public static let charcoal = rgb(0x1D1B1B)
        static let plateTop = rgb(0xF8F3EA)
        static let plateBottom = rgb(0xE6DDCC)
    }

    /// The shared cross-stitch motifs (docs/brand.md): R red, G gold, L linen, . bare cloth.
    /// `knot` is the rhombus the thread starts from.
    public static let motifs: [String: [String]] = [
        "romb": ["...G...", "..G.G..", ".G.R.G.", "G.RRR.G", ".G.R.G.", "..G.G..", "...G..."],
        "star": ["R...R...R", ".R..R..R.", "..R.R.R..", "...RRR...", "RRRRGRRRR", "...RRR...", "..R.R.R..", ".R..R..R.", "R...R...R"],
        "cross": [".G.", "GGG", ".G."],
        "knot": ["..R..", ".RGR.", "RGGGR", ".RGR.", "..R.."],
    ]

    // MARK: Geometry (1024 grid, y down). Keep identical to website/scripts/gen-brand.mjs (SPEC).

    struct Needle { let ex, ey, px, py, half, eyeAt, eyeLen, eyeHalf: CGFloat }
    struct Spec {
        let thread: String
        let width: CGFloat
        let knot: (cx: CGFloat, cy: CGFloat, cell: CGFloat)
        let needle: Needle
        let glyph: CGRect
    }

    static let full = Spec(
        thread: "M262 642C330 642 420 590 470 500C505 435 530 370 512 342C494 316 458 334 444 382"
            + "C420 462 370 590 362 670C356 730 400 754 460 738C520 722 580 680 620 642"
            + "C650 614 676 586 688 558C700 526 662 512 640 538C618 564 628 616 680 620"
            + "C750 624 830 570 858 470C876 410 882 330 873 262C870 238 866 222 860 206",
        width: 20,
        knot: (214, 642, 19),
        needle: Needle(ex: 902, ey: 228, px: 668, py: 462, half: 17, eyeAt: 44, eyeLen: 64, eyeHalf: 9.5),
        glyph: CGRect(x: 150, y: 160, width: 790, height: 640))

    static let small = Spec(
        thread: "M262 672C350 670 440 614 486 524C520 454 542 374 512 342C482 312 446 354 440 428C430 548 446 674 530 688"
            + "C630 706 770 624 820 454C842 384 846 324 838 262C836 248 833 238 830 230",
        width: 60,
        knot: (214, 672, 30),
        needle: Needle(ex: 886, ey: 200, px: 660, py: 426, half: 32, eyeAt: 66, eyeLen: 74, eyeHalf: 13),
        glyph: CGRect(x: 120, y: 160, width: 800, height: 620))

    public static let plateRect = CGRect(x: 100, y: 100, width: 824, height: 824)

    /// Places the mark on the plate: its ink (thread with its width, needle, knot) is scaled into a box centred on the
    /// plate, 600 units wide for the full mark and 650 for the small one (which has to read at 16 px), so it keeps a
    /// clear margin from the rounded corners. Without it the needle ran into the corner. The numbers come from the
    /// ink bounds (full 166.5…919 × 196…752.8, small 136…918 × 168…750) and are mirrored in
    /// website/scripts/gen-brand.mjs (PLATE_FIT). The glyph style is cropped to the drawing and doesn't use it.
    public static func plateFit(detail: Bool) -> CGAffineTransform {
        detail ? CGAffineTransform(a: 0.7973, b: 0, c: 0, d: 0.7973, tx: 79.25, ty: 133.73)
            : CGAffineTransform(a: 0.8312, b: 0, c: 0, d: 0.8312, tx: 73.95, ty: 130.48)
    }

    /// The plate: a superellipse (n = 5), Apple's continuous corner shape.
    public static func platePath() -> CGPath {
        let p = CGMutablePath()
        let a: CGFloat = 412, n: CGFloat = 5, steps = 240
        for i in 0..<steps {
            let t = CGFloat(i) / CGFloat(steps) * 2 * .pi
            let c = cos(t), s = sin(t)
            let pt = CGPoint(x: 512 + a * (c < 0 ? -1 : 1) * pow(abs(c), 2 / n), y: 512 + a * (s < 0 ? -1 : 1) * pow(abs(s), 2 / n))
            if i == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
        }
        p.closeSubpath()
        return p
    }

    /// The thread's centre line (stroke it at `threadWidth(detail:)` with round caps and joins).
    public static func threadPath(detail: Bool = true) -> CGPath { parse(detail ? full.thread : small.thread) }
    public static func threadWidth(detail: Bool = true) -> CGFloat { detail ? full.width : small.width }

    /// The needle with its eye as a hole: fill with the even-odd rule.
    public static func needlePath(detail: Bool = true) -> CGPath {
        let v = (detail ? full : small).needle
        let len = hypot(v.px - v.ex, v.py - v.ey)
        let d = CGPoint(x: (v.px - v.ex) / len, y: (v.py - v.ey) / len), n = CGPoint(x: -d.y, y: d.x)
        func at(_ t: CGFloat, _ o: CGFloat) -> CGPoint { CGPoint(x: v.ex + d.x * t + n.x * o, y: v.ey + d.y * t + n.y * o) }
        let h = v.half, k: CGFloat = 0.5523, sh = len * 0.22
        let p = CGMutablePath()
        // Body: straight shoulder, tapered point, round eye end.
        p.move(to: at(0, h)); p.addLine(to: at(sh, h))
        p.addQuadCurve(to: at(len, 0), control: at(len * 0.62, h * 0.55))
        p.addQuadCurve(to: at(sh, -h), control: at(len * 0.62, -h * 0.55))
        p.addLine(to: at(0, -h))
        p.addCurve(to: at(-h, 0), control1: at(-k * h, -h), control2: at(-h, -k * h))
        p.addCurve(to: at(0, h), control1: at(-h, k * h), control2: at(-k * h, h))
        p.closeSubpath()
        // Eye: a capsule slot along the axis.
        let e = v.eyeHalf, t0 = v.eyeAt - v.eyeLen / 2 + e, t1 = v.eyeAt + v.eyeLen / 2 - e
        p.move(to: at(t0, e)); p.addLine(to: at(t1, e))
        p.addCurve(to: at(t1 + e, 0), control1: at(t1 + k * e, e), control2: at(t1 + e, k * e))
        p.addCurve(to: at(t1, -e), control1: at(t1 + e, -k * e), control2: at(t1 + k * e, -e))
        p.addLine(to: at(t0, -e))
        p.addCurve(to: at(t0 - e, 0), control1: at(t0 - k * e, -e), control2: at(t0 - e, -k * e))
        p.addCurve(to: at(t0, e), control1: at(t0 - e, k * e), control2: at(t0 - k * e, e))
        p.closeSubpath()
        return p
    }

    /// X stitches for a grid, grouped by colour key, as line paths (stroke at 0.36 of a cell, round caps).
    public static func stitches(_ grid: [String], origin: CGPoint, cell: CGFloat, inset: CGFloat = 0.14) -> [Character: CGPath] {
        var out: [Character: CGMutablePath] = [:]
        let pad = cell * inset
        for (j, row) in grid.enumerated() {
            for (i, ch) in row.enumerated() where ch != "." {
                let x = origin.x + CGFloat(i) * cell, y = origin.y + CGFloat(j) * cell
                let p = out[ch] ?? CGMutablePath()
                p.move(to: CGPoint(x: x + pad, y: y + pad)); p.addLine(to: CGPoint(x: x + cell - pad, y: y + cell - pad))
                p.move(to: CGPoint(x: x + cell - pad, y: y + pad)); p.addLine(to: CGPoint(x: x + pad, y: y + cell - pad))
                out[ch] = p
            }
        }
        return out.mapValues { $0 as CGPath }
    }

    // MARK: Drawing

    /// Draws the mark scaled to fit `rect` (square). The context must be y-down.
    public static func draw(in ctx: CGContext, rect: CGRect, style: Style, detail: Bool? = nil) {
        let side = min(rect.width, rect.height)
        let fine = detail ?? (side >= 40)
        let spec = fine ? full : small
        ctx.saveGState()
        let src: CGRect
        switch style {
        case .icon: src = CGRect(x: 0, y: 0, width: 1024, height: 1024)
        case .tile: src = plateRect
        case .glyph:
            let g = spec.glyph, s = max(g.width, g.height)
            src = CGRect(x: g.midX - s / 2, y: g.midY - s / 2, width: s, height: s)
        }
        let scale = side / src.width
        ctx.translateBy(x: rect.midX - src.midX * scale, y: rect.midY - src.midY * scale)
        ctx.scaleBy(x: scale, y: scale)

        let plate = platePath()
        switch style {
        case .icon:
            ctx.saveGState()
            // Shadows are set in device space: negative height is downward in a y-up bitmap.
            ctx.setShadow(offset: CGSize(width: 0, height: -12 * scale), blur: 28 * scale, color: rgb(0x000000, alpha: 0.22))
            ctx.addPath(plate); ctx.setFillColor(Palette.plateBottom); ctx.fillPath()
            ctx.restoreGState()
            ctx.saveGState()
            ctx.addPath(plate); ctx.clip()
            linear(ctx, [Palette.plateTop, Palette.plateBottom], from: CGPoint(x: 0, y: 100), to: CGPoint(x: 0, y: 924))
            if fine && side >= 256 { weave(ctx) }
        case .tile:
            ctx.addPath(plate); ctx.setFillColor(rgb(0xFAF7F1)); ctx.fillPath()
        case .glyph:
            break
        }

        // The mark, lifted off the cloth by a soft shadow in the icon.
        if style == .icon {
            ctx.setShadow(offset: CGSize(width: 0, height: -(fine ? 6 : 5) * scale), blur: (fine ? 10 : 8) * scale, color: rgb(0x3A1A0A, alpha: 0.26))
            ctx.beginTransparencyLayer(auxiliaryInfo: nil)
        }
        ctx.saveGState()
        if style != .glyph { ctx.concatenate(plateFit(detail: fine)) }
        drawMark(ctx, spec: spec, fine: fine, highlight: style == .icon && fine)
        ctx.restoreGState()
        if style == .icon {
            ctx.endTransparencyLayer()
            ctx.setShadow(offset: .zero, blur: 0, color: nil)
            // Rim light on the plate edge, inside the plate clip.
            ctx.addPath(plate); ctx.setStrokeColor(rgb(0xFFFFFF, alpha: 0.6)); ctx.setLineWidth(4); ctx.strokePath()
            ctx.restoreGState()
        } else if style == .tile {
            // A hairline so the linen plate holds its edge on a linen sidebar.
            ctx.addPath(plate); ctx.setStrokeColor(rgb(0x1D1B1B, alpha: fine ? 0.14 : 0.2)); ctx.setLineWidth(max(fine ? 12 : 30, 1 / scale)); ctx.strokePath()
        }
        ctx.restoreGState()
    }

    static func drawMark(_ ctx: CGContext, spec: Spec, fine: Bool, highlight: Bool) {
        // Thread first: the needle lies on top, so the thread shows through the eye.
        let thread = parse(spec.thread)
        ctx.setLineCap(.round); ctx.setLineJoin(.round)
        ctx.addPath(thread); ctx.setStrokeColor(Palette.red); ctx.setLineWidth(spec.width); ctx.strokePath()
        if highlight {
            ctx.saveGState()
            ctx.translateBy(x: -2, y: -3)
            ctx.addPath(thread); ctx.setStrokeColor(rgb(0xC9474D, alpha: 0.5)); ctx.setLineWidth(spec.width * 0.3); ctx.strokePath()
            ctx.restoreGState()
        }
        // Needle, gold, with the eye cut out.
        let needle = needlePath(detail: fine)
        ctx.saveGState()
        ctx.addPath(needle); ctx.clip(using: .evenOdd)
        let b = needle.boundingBox
        linear(ctx, [Palette.goldHi, Palette.goldLo], from: CGPoint(x: b.minX, y: b.minY), to: CGPoint(x: b.maxX, y: b.maxY))
        ctx.restoreGState()
        // The start knot.
        let (cx, cy, s) = spec.knot
        if fine {
            ctx.setLineWidth(s * 0.36); ctx.setLineCap(.round)
            let paths = stitches(motifs["knot"]!, origin: CGPoint(x: cx - 2.5 * s, y: cy - 2.5 * s), cell: s)
            for (key, colour) in [("R", Palette.red), ("G", Palette.gold)] as [(Character, CGColor)] {
                if let p = paths[key] { ctx.addPath(p); ctx.setStrokeColor(colour); ctx.strokePath() }
            }
        } else {
            for (q, colour) in [(s * 2.6, Palette.red), (s * 1.1, Palette.gold)] {
                ctx.move(to: CGPoint(x: cx, y: cy - q)); ctx.addLine(to: CGPoint(x: cx + q, y: cy))
                ctx.addLine(to: CGPoint(x: cx, y: cy + q)); ctx.addLine(to: CGPoint(x: cx - q, y: cy)); ctx.closePath()
                ctx.setFillColor(colour); ctx.fillPath()
            }
        }
    }

    /// The fine linen weave of the icon plate: warp and weft every 4 units.
    static func weave(_ ctx: CGContext) {
        ctx.saveGState()
        ctx.setLineWidth(1.6); ctx.setStrokeColor(rgb(0x8C7A5E, alpha: 0.07))
        var y: CGFloat = 102
        while y < 924 { ctx.move(to: CGPoint(x: 100, y: y)); ctx.addLine(to: CGPoint(x: 924, y: y)); y += 4 }
        ctx.strokePath()
        ctx.setLineWidth(1.2); ctx.setStrokeColor(rgb(0xFFFFFF, alpha: 0.22))
        var x: CGFloat = 102
        while x < 924 { ctx.move(to: CGPoint(x: x, y: 100)); ctx.addLine(to: CGPoint(x: x, y: 924)); x += 4 }
        ctx.strokePath()
        ctx.restoreGState()
    }

    // MARK: Helpers

    /// Parses absolute M, L and C path data (the subset the thread uses).
    static func parse(_ d: String) -> CGPath {
        let p = CGMutablePath()
        var nums: [CGFloat] = [], cmd: Character = "M", token = ""
        func flushNumber() { if let v = Double(token) { nums.append(CGFloat(v)) }; token = "" }
        func emit() {
            switch cmd {
            case "M":
                var i = 0
                while i + 1 < nums.count {
                    let pt = CGPoint(x: nums[i], y: nums[i + 1])
                    if i == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
                    i += 2
                }
            case "L": var i = 0; while i + 1 < nums.count { p.addLine(to: CGPoint(x: nums[i], y: nums[i + 1])); i += 2 }
            case "C": var i = 0; while i + 5 < nums.count {
                p.addCurve(to: CGPoint(x: nums[i + 4], y: nums[i + 5]), control1: CGPoint(x: nums[i], y: nums[i + 1]), control2: CGPoint(x: nums[i + 2], y: nums[i + 3])); i += 6 }
            default: break
            }
            nums = []
        }
        for ch in d {
            if ch.isLetter { flushNumber(); emit(); cmd = ch }
            else if ch == " " || ch == "," { flushNumber() }
            else if ch == "-" { flushNumber(); token = "-" }
            else { token.append(ch) }
        }
        flushNumber(); emit()
        return p
    }

    static func rgb(_ v: UInt32, alpha: CGFloat = 1) -> CGColor {
        CGColor(srgbRed: CGFloat(v >> 16 & 0xFF) / 255, green: CGFloat(v >> 8 & 0xFF) / 255, blue: CGFloat(v & 0xFF) / 255, alpha: alpha)
    }

    static func linear(_ ctx: CGContext, _ colors: [CGColor], locations: [CGFloat]? = nil, from: CGPoint, to: CGPoint) {
        guard let g = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: colors as CFArray, locations: locations) else { return }
        ctx.drawLinearGradient(g, start: from, end: to, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
    }
}
