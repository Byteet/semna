import CoreGraphics
import CoreText
import Foundation

/// A plain, printable record of a verification, as an A4 PDF. It describes the check and does not sign anything.
public enum VerificationReport {
    public struct Section {
        public let heading: String
        public let rows: [(label: String, value: String)]
        public init(heading: String, rows: [(label: String, value: String)]) { self.heading = heading; self.rows = rows }
    }

    public static func pdf(title: String, sections: [Section], footer: String) throws -> Data {
        let text = NSMutableAttributedString()
        func font(_ size: CGFloat, bold: Bool = false) -> CTFont {
            CTFontCreateWithName((bold ? "HelveticaNeue-Bold" : "HelveticaNeue") as CFString, size, nil)
        }
        let ink = CGColor(srgbRed: 0.08, green: 0.08, blue: 0.10, alpha: 1)
        let muted = CGColor(srgbRed: 0.35, green: 0.35, blue: 0.40, alpha: 1)
        func add(_ s: String, _ f: CTFont, _ color: CGColor, before: CGFloat = 0, after: CGFloat = 0) {
            var settings = [
                CTParagraphStyleSetting(spec: .paragraphSpacingBefore, valueSize: MemoryLayout<CGFloat>.size, value: withUnsafePointer(to: before) { UnsafeRawPointer($0) }),
                CTParagraphStyleSetting(spec: .paragraphSpacing, valueSize: MemoryLayout<CGFloat>.size, value: withUnsafePointer(to: after) { UnsafeRawPointer($0) }),
            ]
            let style = CTParagraphStyleCreate(&settings, settings.count)
            text.append(NSAttributedString(string: s + "\n", attributes: [
                NSAttributedString.Key(kCTFontAttributeName as String): f,
                NSAttributedString.Key(kCTForegroundColorAttributeName as String): color,
                NSAttributedString.Key(kCTParagraphStyleAttributeName as String): style,
            ]))
        }
        add(title, font(20, bold: true), ink, after: 14)
        for section in sections {
            add(section.heading, font(13, bold: true), ink, before: 14, after: 6)
            for row in section.rows {
                add(row.label, font(9), muted, before: 4)
                add(row.value, font(11), ink, after: 2)
            }
        }
        add(footer, font(9), muted, before: 22)

        let out = NSMutableData()
        var page = CGRect(x: 0, y: 0, width: 595, height: 842)
        guard let consumer = CGDataConsumer(data: out as CFMutableData), let ctx = CGContext(consumer: consumer, mediaBox: &page, nil) else {
            throw SemnaError.io("The report could not be created.")
        }
        let setter = CTFramesetterCreateWithAttributedString(text as CFAttributedString)
        var position = 0
        let frameRect = page.insetBy(dx: 54, dy: 54)
        repeat {
            ctx.beginPDFPage(nil)
            let frame = CTFramesetterCreateFrame(setter, CFRange(location: position, length: 0), CGPath(rect: frameRect, transform: nil), nil)
            CTFrameDraw(frame, ctx)
            let visible = CTFrameGetVisibleStringRange(frame)
            ctx.endPDFPage()
            guard visible.length > 0 else { break }
            position += visible.length
        } while position < text.length
        ctx.closePDF()
        return out as Data
    }
}
