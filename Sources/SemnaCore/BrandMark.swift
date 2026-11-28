import CoreGraphics

/// The Semna mark, shared by the stamp, the icon script and the UI: a seal with a signature stroke through it.
public enum BrandMark {
    public static func ring(in r: CGRect) -> CGPath {
        let path = CGMutablePath()
        let count = 16
        let c = CGPoint(x: r.midX, y: r.midY)
        let outer = min(r.width, r.height) / 2
        let inner = outer * 0.91
        for i in 0...(count * 12) {
            let t = CGFloat(i) / CGFloat(count * 12) * 2 * .pi
            let radius = inner + (outer - inner) * (0.5 + 0.5 * cos(t * CGFloat(count)))
            let p = CGPoint(x: c.x + radius * cos(t), y: c.y + radius * sin(t))
            if i == 0 { path.move(to: p) } else { path.addLine(to: p) }
        }
        path.closeSubpath()
        return path
    }

    /// The signature stroke, as a filled shape in the same rect.
    public static func stroke(in r: CGRect) -> CGPath {
        let s = min(r.width, r.height)
        let o = CGPoint(x: r.midX - s / 2, y: r.midY - s / 2)
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: o.x + x * s, y: o.y + y * s) }
        let line = CGMutablePath()
        line.move(to: p(0.19, 0.39))
        line.addCurve(to: p(0.47, 0.70), control1: p(0.31, 0.27), control2: p(0.53, 0.42))
        line.addCurve(to: p(0.47, 0.33), control1: p(0.42, 0.90), control2: p(0.28, 0.62))
        line.addCurve(to: p(0.81, 0.53), control1: p(0.58, 0.24), control2: p(0.69, 0.55))
        return line.copy(strokingWithWidth: s * 0.062, lineCap: .round, lineJoin: .round, miterLimit: 2)
    }
}

extension BrandMark {
    /// The red full stop that ends the signature.
    public static func dot(in r: CGRect) -> CGRect {
        let s = min(r.width, r.height)
        let o = CGPoint(x: r.midX - s / 2, y: r.midY - s / 2)
        return CGRect(x: o.x + s * 0.76, y: o.y + s * 0.26, width: s * 0.095, height: s * 0.095)
    }
}
