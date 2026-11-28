// Renders the app icon from the shared BrandMark geometry, so the icon and the in-app mark are always identical.
// Build: swiftc -parse-as-library scripts/make-icon.swift Sources/SemnaCore/BrandMark.swift -o .build/make-icon
// Icon:  .build/make-icon <dir>/AppIcon.iconset && iconutil -c icns <dir>/AppIcon.iconset -o Resources/AppIcon.icns
// Preview of the in-app mark: .build/make-icon --preview <dir>   (tile and glyph at 30 pt, 1x and 2x, light and dark)
import AppKit
import CoreGraphics

@main
struct MakeIcon {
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
