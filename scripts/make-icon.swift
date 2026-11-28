// Renders Resources/AppIcon.icns from the shared BrandMark paths.
// Build: swiftc -parse-as-library scripts/make-icon.swift Sources/SemnaCore/BrandMark.swift -o .build/make-icon
import AppKit
import CoreGraphics

@main
struct MakeIcon {
    static func render(_ px: Int) -> Data {
        let s = CGFloat(px)
        let cs = CGColorSpace(name: CGColorSpace.sRGB)!
        let ctx = CGContext(data: nil, width: px, height: px, bitsPerComponent: 8, bytesPerRow: 0, space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        // Apple's icon grid: the plate sits inside the canvas with a small margin.
        let plate = CGRect(x: s * 0.098, y: s * 0.098, width: s * 0.804, height: s * 0.804)
        let shape = CGPath(roundedRect: plate, cornerWidth: s * 0.18, cornerHeight: s * 0.18, transform: nil)
        ctx.saveGState()
        ctx.addPath(shape); ctx.clip()
        let gradient = CGGradient(colorsSpace: cs, colors: [
            CGColor(srgbRed: 0.20, green: 0.23, blue: 0.62, alpha: 1),
            CGColor(srgbRed: 0.075, green: 0.086, blue: 0.27, alpha: 1),
        ] as CFArray, locations: [0, 1])!
        ctx.drawLinearGradient(gradient, start: CGPoint(x: plate.minX, y: plate.maxY), end: CGPoint(x: plate.maxX, y: plate.minY), options: [])
        ctx.restoreGState()
        let side = s * 0.56
        let mark = CGRect(x: (s - side) / 2, y: (s - side) / 2, width: side, height: side)
        ctx.addPath(BrandMark.ring(in: mark))
        ctx.setFillColor(CGColor(srgbRed: 0.98, green: 0.97, blue: 0.94, alpha: 1))
        ctx.fillPath()
        ctx.addPath(BrandMark.stroke(in: mark))
        ctx.setFillColor(CGColor(srgbRed: 0.106, green: 0.122, blue: 0.361, alpha: 1))
        ctx.fillPath()
        let dot = BrandMark.dot(in: mark)
        ctx.setFillColor(CGColor(srgbRed: 0.847, green: 0.263, blue: 0.161, alpha: 1))
        ctx.fillEllipse(in: dot)
        return NSBitmapImageRep(cgImage: ctx.makeImage()!).representation(using: .png, properties: [:])!
    }

    static func main() throws {
        let set = URL(fileURLWithPath: CommandLine.arguments[1])
        try FileManager.default.createDirectory(at: set, withIntermediateDirectories: true)
        for size in [16, 32, 128, 256, 512] {
            try render(size).write(to: set.appendingPathComponent("icon_\(size)x\(size).png"))
            try render(size * 2).write(to: set.appendingPathComponent("icon_\(size)x\(size)@2x.png"))
        }
    }
}
