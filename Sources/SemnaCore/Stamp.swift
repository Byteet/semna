import CoreGraphics
import CoreText
import Foundation

public struct StampContent: Equatable, Sendable {
    public var title: String
    public var signerName: String
    public var dateLine: String
    public var detailLine: String
    /// The issuing authority, read from the certificate. This is what tells a reader where the signature's trust comes from.
    public var issuerLine: String
    public init(title: String, signerName: String, dateLine: String, detailLine: String, issuerLine: String) {
        self.title = title; self.signerName = signerName; self.dateLine = dateLine; self.detailLine = detailLine; self.issuerLine = issuerLine
    }
}

public enum StampRenderer {
    public struct Raster { public let width: Int; public let height: Int; public let rgb: Data; public let alpha: Data }

    /// Draws the stamp in a CGContext of `size` points. Deliberately carries no app name or logo: signed documents
    /// are legal records, so the stamp states only facts about the signature.
    public static func draw(_ c: StampContent, size: CGSize, in ctx: CGContext) {
        let strong = CGColor(srgbRed: 0.08, green: 0.08, blue: 0.10, alpha: 1)
        let muted = CGColor(srgbRed: 0.30, green: 0.30, blue: 0.34, alpha: 1)
        let scale = size.height / 56
        let box = CGRect(origin: .zero, size: size).insetBy(dx: 0.5, dy: 0.5)
        let rounded = CGPath(roundedRect: box, cornerWidth: 3 * scale, cornerHeight: 3 * scale, transform: nil)
        ctx.addPath(rounded)
        ctx.setFillColor(CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 0.92))
        ctx.fillPath()
        ctx.addPath(rounded)
        ctx.setStrokeColor(CGColor(srgbRed: 0.45, green: 0.45, blue: 0.48, alpha: 1))
        ctx.setLineWidth(0.6 * scale)
        ctx.strokePath()

        let textX = 8 * scale
        let width = size.width - textX - 6 * scale
        func line(_ s: String, _ y: CGFloat, _ size: CGFloat, _ weight: CGFloat, _ color: CGColor) {
            let attrs = [kCTFontFamilyNameAttribute: "Helvetica Neue", kCTFontTraitsAttribute: [kCTFontWeightTrait: weight]] as [CFString: Any]
            let descriptor = CTFontDescriptorCreateWithAttributes(attrs as CFDictionary)
            var fontSize = size * scale
            var ctLine: CTLine
            // Bounded, because with a zero or negative box (scale 0, width < 0) neither exit condition is ever met.
            var tries = 0
            repeat {
                let font = CTFontCreateWithFontDescriptor(descriptor, fontSize, nil)
                let string = CFAttributedStringCreate(nil, s as CFString, [kCTFontAttributeName: font, kCTForegroundColorAttributeName: color] as CFDictionary)!
                ctLine = CTLineCreateWithAttributedString(string)
                tries += 1
                if CGFloat(CTLineGetTypographicBounds(ctLine, nil, nil, nil)) <= width || fontSize < 4 * scale || tries >= 60 { break }
                fontSize *= 0.95
            } while true
            ctx.textPosition = CGPoint(x: textX, y: y * scale)
            CTLineDraw(ctLine, ctx)
        }
        ctx.textMatrix = .identity
        line(c.title, 46.5, 6.2, 0, muted)
        line(c.signerName, 35, 10, 0.4, strong)
        line(c.dateLine, 24.5, 6.6, 0, muted)
        line(c.detailLine, 15.5, 6.6, 0, muted)
        line(c.issuerLine, 6.5, 6.6, 0, muted)
    }

    /// Rasterised at 4x and stored as images, so Romanian and Cyrillic names need no embedded font.
    public static func renderRaster(_ c: StampContent, size: CGSize) throws -> Raster {
        // Int(_:) traps on infinite or NaN sizes, and a huge box would ask for gigabytes of bitmap.
        guard size.width.isFinite, size.height.isFinite, size.width > 0, size.height > 0,
              size.width <= PDFSigner.maxStampEdge, size.height <= PDFSigner.maxStampEdge else {
            throw SemnaError.pdfMalformed("could not render stamp")
        }
        // 4x for print quality, lowered for very large boxes (over about 1000 x 1000 points) so the bitmap stays near
        // 4 million pixels. The image is drawn into the box's size either way, so only its resolution changes.
        let factor = min(4, (4_000_000 / (size.width * size.height)).squareRoot())
        let w = max(Int((size.width * factor).rounded()), 1), h = max(Int((size.height * factor).rounded()), 1)
        guard let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                                  space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else {
            throw SemnaError.pdfMalformed("could not render stamp")
        }
        ctx.scaleBy(x: factor, y: factor)
        draw(c, size: size, in: ctx)
        guard let raw = ctx.data else { throw SemnaError.pdfMalformed("could not render stamp") }
        let bytes = raw.bindMemory(to: UInt8.self, capacity: w * h * 4)
        var rgb = Data(capacity: w * h * 3), alpha = Data(capacity: w * h)
        for y in 0..<h {
            for x in 0..<w {
                let p = (y * w + x) * 4
                let a = bytes[p + 3]
                func un(_ v: UInt8) -> UInt8 { a == 0 ? 255 : UInt8(min(255, Int(v) * 255 / Int(a))) }
                rgb.append(un(bytes[p])); rgb.append(un(bytes[p + 1])); rgb.append(un(bytes[p + 2]))
                alpha.append(a)
            }
        }
        return Raster(width: w, height: h, rgb: rgb, alpha: alpha)
    }
}
