// Renders the app icon from the shared BrandMark geometry, so the icon and the in-app mark are always identical.
// Build: swiftc -parse-as-library scripts/make-icon.swift Sources/SemnaCore/BrandMark.swift -o .build/make-icon
// Icon:  .build/make-icon <dir>/AppIcon.iconset && iconutil -c icns <dir>/AppIcon.iconset -o Resources/AppIcon.icns
// Preview of the in-app mark: .build/make-icon --preview <dir>   (tile and glyph at 30 pt, 1x and 2x, light and dark)
// Liquid Glass layers: .build/make-icon --layers Resources/Semna.icon/Assets   (thread, needle, knot-red, knot-gold .svg)
//   The plate is the canvas: each SVG is 1024 x 1024 with viewBox = BrandMark.plateRect, so the mark sits on the
//   Icon Composer canvas where it sits on the .icns plate (icon.json then scales the groups to 90%). Strokes are
//   outlined to fills, so the layers carry the exact BrandMark geometry. Linen fill, glass and appearances live in
//   Resources/Semna.icon/icon.json.
import AppKit
import CoreGraphics

@main
struct MakeIcon {
    /// SVG path data for a CGPath (absolute M, L, Q, C, Z), two decimals.
    static func n(_ v: CGFloat) -> String {
        var s = String(format: "%.2f", Double(v))
        while s.hasSuffix("0") { s.removeLast() }
        if s.hasSuffix(".") { s.removeLast() }
        return s == "-0" ? "0" : s
    }

    static func svgPath(_ path: CGPath) -> String {
        func pt(_ p: CGPoint) -> String { "\(n(p.x)) \(n(p.y))" }
        var d = ""
        path.applyWithBlock { el in
            let p = el.pointee.points
            switch el.pointee.type {
            case .moveToPoint: d += "M\(pt(p[0]))"
            case .addLineToPoint: d += "L\(pt(p[0]))"
            case .addQuadCurveToPoint: d += "Q\(pt(p[0])) \(pt(p[1]))"
            case .addCurveToPoint: d += "C\(pt(p[0])) \(pt(p[1])) \(pt(p[2]))"
            case .closeSubpath: d += "Z"
            @unknown default: break
            }
        }
        return d
    }

    static func hex(_ c: CGColor) -> String {
        let v = c.converted(to: CGColorSpace(name: CGColorSpace.sRGB)!, intent: .defaultIntent, options: nil)!.components!
        return String(format: "#%02X%02X%02X", Int((v[0] * 255).rounded()), Int((v[1] * 255).rounded()), Int((v[2] * 255).rounded()))
    }

    /// One Icon Composer layer: 1024 pt square, the plate rect as viewBox.
    static func svg(_ body: String, defs: String = "") -> String {
        let r = BrandMark.plateRect
        return """
        <svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="\(Int(r.minX)) \(Int(r.minY)) \(Int(r.width)) \(Int(r.height))">
        \(defs.isEmpty ? "" : "<defs>\(defs)</defs>\n")\(body)
        </svg>

        """
    }

    /// The full (detail) mark split into the three foreground layers of Resources/Semna.icon.
    static func layers(_ dir: URL) throws {
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let spec = BrandMark.full
        // The same placement on the plate as the flat icon and the in-app tile.
        var fit = BrandMark.plateFit(detail: true)
        let thread = BrandMark.threadPath(detail: true)
            .copy(strokingWithWidth: spec.width, lineCap: .round, lineJoin: .round, miterLimit: 10).copy(using: &fit)!
        let needle = BrandMark.needlePath(detail: true).copy(using: &fit)!
        let b = needle.boundingBox
        let (cx, cy, s) = spec.knot
        let stitches = BrandMark.stitches(BrandMark.motifs["knot"]!, origin: CGPoint(x: cx - 2.5 * s, y: cy - 2.5 * s), cell: s)
        func stitch(_ key: Character) -> String {
            svgPath(stitches[key]!.copy(strokingWithWidth: s * 0.36, lineCap: .round, lineJoin: .round, miterLimit: 10).copy(using: &fit)!)
        }
        let P = BrandMark.Palette.self
        let files: [(String, String)] = [
            ("thread.svg", svg("<path fill=\"\(hex(P.red))\" d=\"\(svgPath(thread))\"/>")),
            ("needle.svg", svg(
                "<path fill=\"url(#gold)\" fill-rule=\"evenodd\" d=\"\(svgPath(needle))\"/>",
                defs: "<linearGradient id=\"gold\" gradientUnits=\"userSpaceOnUse\" x1=\"\(n(b.minX))\" y1=\"\(n(b.minY))\" x2=\"\(n(b.maxX))\" y2=\"\(n(b.maxY))\">"
                    + "<stop offset=\"0\" stop-color=\"\(hex(P.goldHi))\"/><stop offset=\"1\" stop-color=\"\(hex(P.goldLo))\"/></linearGradient>")),
            // The knot in two layers (red stitches, gold heart), so the mono appearance can keep the heart apart.
            ("knot-red.svg", svg("<path fill=\"\(hex(P.red))\" d=\"\(stitch("R"))\"/>")),
            ("knot-gold.svg", svg("<path fill=\"\(hex(P.gold))\" d=\"\(stitch("G"))\"/>")),
        ]
        for (name, text) in files { try text.write(to: dir.appendingPathComponent(name), atomically: true, encoding: .utf8) }
    }

    /// A y-down bitmap context of `px` pixels, filled with `background` (nil = transparent).
    static func canvas(_ w: Int, _ h: Int, background: CGColor? = nil) -> CGContext {
        let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0,
                            space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        if let background { ctx.setFillColor(background); ctx.fill(CGRect(x: 0, y: 0, width: w, height: h)) }
        ctx.translateBy(x: 0, y: CGFloat(h))
        ctx.scaleBy(x: 1, y: -1)
        return ctx
    }

    static func png(_ ctx: CGContext) -> Data {
        NSBitmapImageRep(cgImage: ctx.makeImage()!).representation(using: .png, properties: [:])!
    }

    static func icon(_ px: Int) -> Data {
        let ctx = canvas(px, px)
        // 16 and 32 px use the simplified token; everything from 64 px up carries the stitched band.
        BrandMark.draw(in: ctx, rect: CGRect(x: 0, y: 0, width: px, height: px), style: .icon, detail: px > 32)
        return png(ctx)
    }

    static func main() throws {
        let args = CommandLine.arguments
        if args.count > 2, args[1] == "--layers" {
            try layers(URL(fileURLWithPath: args[2]))
            return
        }
        if args.count > 2, args[1] == "--preview" {
            let dir = URL(fileURLWithPath: args[2])
            try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            let grounds: [(String, CGColor)] = [("light", CGColor(srgbRed: 0.918, green: 0.890, blue: 0.839, alpha: 1)),
                                                ("dark", CGColor(srgbRed: 0.114, green: 0.106, blue: 0.106, alpha: 1))]
            for (name, ground) in grounds {
                for scale in [1, 2] {
                    for (styleName, style) in [("tile", BrandMark.Style.tile), ("glyph", BrandMark.Style.glyph)] {
                        for pt in [16, 24, 30, 38, 72] {
                            let px = pt * scale, pad = 8 * scale
                            let ctx = canvas(px + 2 * pad, px + 2 * pad, background: ground)
                            BrandMark.draw(in: ctx, rect: CGRect(x: pad, y: pad, width: px, height: px), style: style, detail: pt >= 40)
                            try png(ctx).write(to: dir.appendingPathComponent("mark-\(styleName)-\(pt)pt@\(scale)x-\(name).png"))
                        }
                    }
                }
            }
            return
        }
        let set = URL(fileURLWithPath: args[1])
        try FileManager.default.createDirectory(at: set, withIntermediateDirectories: true)
        for size in [16, 32, 128, 256, 512] {
            try icon(size).write(to: set.appendingPathComponent("icon_\(size)x\(size).png"))
            try icon(size * 2).write(to: set.appendingPathComponent("icon_\(size)x\(size)@2x.png"))
        }
        try icon(1024).write(to: set.appendingPathComponent("../icon-1024.png"))
    }
}
