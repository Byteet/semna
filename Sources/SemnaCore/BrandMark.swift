import CoreGraphics
import Foundation

/// The Semna mark: a USB signing token in embroidery red with a gold plug, crossed by a cross-stitched band
/// like the sleeve band (altiță) of the Moldovan ie, on a charcoal plate (palette "Ie", docs/brand.md).
///
/// One geometry for everything: the app icon (scripts/make-icon.swift renders Resources/AppIcon.icns from it),
/// the in-app mark (SemnaMark in Theme.swift) and the website (website/scripts/gen-brand.mjs uses the same
/// numbers). Coordinates live in a 1024 unit grid with y pointing down; the plate spans 100...924.
///
/// Usage: `BrandMark.draw(in: cgContext, rect: r, style: .tile)`. The context must be y-down (SwiftUI's
/// `GraphicsContext.withCGContext` is; flip a bitmap context first). Below 40 points pass `detail: false`
/// (the default picks it from the rect): a bigger token, no contact holes, a solid gold band with one rhombus.
public enum BrandMark {
    public enum Style {
        /// The full app icon: plate with depth, shadows and the stitched band. For the .icns.
        case icon
        /// Flat charcoal plate with the token, for UI headers. A faint rim keeps it visible on dark grounds.
        case tile
        /// The token alone, no plate.
        case glyph
    }

    /// Brand colours (sRGB).
    public enum Palette {
        public static let charcoal = rgb(0x1D1B1B)
        public static let red = rgb(0xA3262A)
        public static let redHi = rgb(0xBE3A40)
        public static let redLo = rgb(0x7E1C20)
        public static let gold = rgb(0xC99A2E)
        public static let goldHi = rgb(0xE8C566)
        public static let goldLo = rgb(0xA97D1C)
        public static let linen = rgb(0xF3EEE4)
        static let plateTop = rgb(0x353030)
        static let plateBottom = rgb(0x121010)
    }

    /// The altiță on the token, one character per stitch: G gold, L linen, R red, . bare cloth.
    /// A romb (rhombus with a red heart) between two small linen crosses, dotted borders above and below.
    public static let band = [
        "G.G.G.G.G.G.G",
        ".............",
        "......G......",
        ".L...G.G...L.",
        "LLL.G.R.G.LLL",
        ".L...G.G...L.",
        "......G......",
        ".............",
        "G.G.G.G.G.G.G",
    ]

    /// The shared motifs (docs/brand.md), for anything else that stitches: the token card, dividers.
    public static let motifs: [String: [String]] = [
        "romb": ["...G...", "..G.G..", ".G.R.G.", "G.RRR.G", ".G.R.G.", "..G.G..", "...G..."],
        "star": ["R...R...R", ".R..R..R.", "..R.R.R..", "...RRR...", "RRRRGRRRR", "...RRR...", "..R.R.R..", ".R..R..R.", "R...R...R"],
        "cross": [".G.", "GGG", ".G."],
    ]

    // MARK: Geometry (1024 grid, y down)

    public static let plateRect = CGRect(x: 100, y: 100, width: 824, height: 824)

    struct Token {
        let body: CGRect, bodyRadius: CGFloat
        let plug: CGRect, plugRadius: CGFloat
        let holes: [CGRect]
        let bandMid: CGFloat
        let k: CGFloat
    }

    static func token(small: Bool) -> Token {
        let k: CGFloat = small ? 1.18 : 1
        let cx: CGFloat = 512
        let bw = 320 * k, bh = 440 * k
        let body = CGRect(x: cx - bw / 2, y: 512 - bh / 2 + 66 * k, width: bw, height: bh)
        let pw = 168 * k, ph = 168 * k
        let plug = CGRect(x: cx - pw / 2, y: body.minY - ph + 30 * k, width: pw, height: ph)
        let hole = 38 * k, gap = 24 * k
        let holes = small ? [] : [
            CGRect(x: cx - gap / 2 - hole, y: plug.minY + 44 * k, width: hole, height: hole),
            CGRect(x: cx + gap / 2, y: plug.minY + 44 * k, width: hole, height: hole),
        ]
        return Token(body: body, bodyRadius: 78 * k, plug: plug, plugRadius: 20 * k, holes: holes, bandMid: body.minY + bh * 0.54, k: k)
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

    /// Token silhouette (plug and body), for masks and monochrome uses.
    public static func silhouette(small: Bool = false) -> CGPath {
        let t = token(small: small)
        let p = CGMutablePath()
        p.addRoundedRect(in: t.plug, cornerWidth: t.plugRadius, cornerHeight: t.plugRadius)
        p.addRoundedRect(in: t.body, cornerWidth: t.bodyRadius, cornerHeight: t.bodyRadius)
        return p
    }

    /// X stitches for a grid, grouped by colour key, as stroked line paths (stroke at 0.3 of a cell, round caps).
    public static func stitches(_ grid: [String], origin: CGPoint, cell: CGFloat) -> [Character: CGPath] {
        var out: [Character: CGMutablePath] = [:]
        let pad = cell * 0.18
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
        let small = !(detail ?? (side >= 40))
        let t = token(small: small)
        ctx.saveGState()
        // Map the grid into rect: the plate (or, for the glyph, the token) fills it.
        let src: CGRect
        if style == .glyph {
            let b = t.plug.union(t.body), s = max(b.width, b.height)
            src = CGRect(x: b.midX - s / 2, y: b.midY - s / 2, width: s, height: s)
        } else {
            src = style == .icon ? CGRect(x: 0, y: 0, width: 1024, height: 1024) : plateRect
        }
        let scale = side / src.width
        ctx.translateBy(x: rect.midX - src.midX * scale, y: rect.midY - src.midY * scale)
        ctx.scaleBy(x: scale, y: scale)

        let plate = platePath()
        if style == .icon {
            ctx.saveGState()
            // Shadows are set in device space: negative height is downward in a y-up bitmap.
            ctx.setShadow(offset: CGSize(width: 0, height: -12 * scale), blur: 28 * scale, color: rgb(0x000000, alpha: 0.3))
            ctx.addPath(plate); ctx.setFillColor(Palette.plateBottom); ctx.fillPath()
            ctx.restoreGState()
            ctx.saveGState()
            ctx.addPath(plate); ctx.clip()
            linear(ctx, [Palette.plateTop, Palette.plateBottom], from: CGPoint(x: 0, y: 100), to: CGPoint(x: 0, y: 924))
            if let glow = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: [rgb(0xFFF6E8, alpha: 0.09), rgb(0xFFF6E8, alpha: 0)] as CFArray, locations: [0, 1]) {
                ctx.drawRadialGradient(glow, startCenter: CGPoint(x: 347, y: 182), startRadius: 0, endCenter: CGPoint(x: 347, y: 182), endRadius: 660, options: [])
            }
            // The token lifts off the plate.
            ctx.saveGState()
            ctx.setShadow(offset: CGSize(width: 0, height: -(small ? 14 : 22) * scale), blur: (small ? 20 : 32) * scale, color: rgb(0x000000, alpha: 0.6))
            ctx.addPath(silhouette(small: small)); ctx.setFillColor(rgb(0x000000, alpha: 0.6)); ctx.fillPath()
            ctx.restoreGState()
        } else if style == .tile {
            ctx.addPath(plate); ctx.setFillColor(Palette.charcoal); ctx.fillPath()
        }

        // Plug, with the two contact holes cut out.
        ctx.saveGState()
        let plug = CGMutablePath()
        plug.addRoundedRect(in: t.plug, cornerWidth: t.plugRadius, cornerHeight: t.plugRadius)
        for h in t.holes { plug.addRoundedRect(in: h, cornerWidth: 6, cornerHeight: 6) }
        ctx.addPath(plug)
        if style == .icon {
            ctx.clip(using: .evenOdd)
            linear(ctx, [Palette.goldHi, Palette.goldLo], from: CGPoint(x: 0, y: t.plug.minY), to: CGPoint(x: 0, y: t.body.minY))
        } else {
            ctx.setFillColor(Palette.gold); ctx.fillPath(using: .evenOdd)
        }
        ctx.restoreGState()

        // Body.
        let body = CGPath(roundedRect: t.body, cornerWidth: t.bodyRadius, cornerHeight: t.bodyRadius, transform: nil)
        ctx.saveGState()
        ctx.addPath(body); ctx.clip()
        if style == .icon {
            linear(ctx, [Palette.redHi, Palette.red, Palette.redLo], locations: [0, 0.5, 1], from: CGPoint(x: 0, y: t.body.minY), to: CGPoint(x: 0, y: t.body.maxY))
        } else {
            ctx.setFillColor(Palette.red); ctx.fill(t.body)
        }
        // The band.
        if small {
            let h = 112 * t.k, d = 46 * t.k, cx = t.body.midX
            ctx.setFillColor(Palette.gold)
            ctx.fill(CGRect(x: t.body.minX, y: t.bandMid - h / 2, width: t.body.width, height: h))
            ctx.setFillColor(Palette.linen)
            ctx.move(to: CGPoint(x: cx, y: t.bandMid - d)); ctx.addLine(to: CGPoint(x: cx + d, y: t.bandMid))
            ctx.addLine(to: CGPoint(x: cx, y: t.bandMid + d)); ctx.addLine(to: CGPoint(x: cx - d, y: t.bandMid)); ctx.closePath()
            ctx.fillPath()
        } else {
            let cell = t.body.width / CGFloat(band[0].count)
            let top = t.bandMid - cell * CGFloat(band.count) / 2
            ctx.setFillColor(Palette.redLo)
            ctx.fill(CGRect(x: t.body.minX, y: top - cell * 0.35, width: t.body.width, height: cell * (CGFloat(band.count) + 0.7)))
            ctx.setLineWidth(cell * 0.3); ctx.setLineCap(.round)
            let colours: [Character: CGColor] = ["G": Palette.gold, "L": Palette.linen, "R": Palette.redHi]
            for (key, path) in stitches(band, origin: CGPoint(x: t.body.minX, y: top), cell: cell) {
                ctx.addPath(path); ctx.setStrokeColor(colours[key] ?? Palette.gold); ctx.strokePath()
            }
        }
        if style == .icon && !small {
            linear(ctx, [rgb(0xFFFFFF, alpha: 0.22), rgb(0xFFFFFF, alpha: 0), rgb(0x000000, alpha: 0), rgb(0x2A0003, alpha: 0.3)], locations: [0, 0.16, 0.84, 1],
                   from: CGPoint(x: t.body.minX, y: 0), to: CGPoint(x: t.body.maxX, y: 0))
        }
        ctx.restoreGState()

        if style == .icon {
            // Rim light on the plate edge, still inside the plate clip.
            ctx.addPath(plate); ctx.setLineWidth(6); ctx.replacePathWithStrokedPath(); ctx.clip()
            linear(ctx, [rgb(0xFFFFFF, alpha: 0.2), rgb(0xFFFFFF, alpha: 0.03), rgb(0x000000, alpha: 0.25)], locations: [0, 0.35, 1], from: CGPoint(x: 0, y: 100), to: CGPoint(x: 0, y: 924))
            ctx.restoreGState()
        } else if style == .tile {
            ctx.addPath(plate); ctx.setStrokeColor(rgb(0xF3EEE4, alpha: 0.1)); ctx.setLineWidth(1 / scale * 1); ctx.strokePath()
        }
        ctx.restoreGState()
    }

    // MARK: Helpers

    static func rgb(_ v: UInt32, alpha: CGFloat = 1) -> CGColor {
        CGColor(srgbRed: CGFloat(v >> 16 & 0xFF) / 255, green: CGFloat(v >> 8 & 0xFF) / 255, blue: CGFloat(v & 0xFF) / 255, alpha: alpha)
    }

    static func linear(_ ctx: CGContext, _ colors: [CGColor], locations: [CGFloat]? = nil, from: CGPoint, to: CGPoint) {
        guard let g = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: colors as CFArray, locations: locations) else { return }
        ctx.drawLinearGradient(g, start: from, end: to, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
    }
}
