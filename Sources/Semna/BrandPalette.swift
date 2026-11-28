import SwiftUI

/// The "Ie" palette (Moldovan traditional embroidery) for surfaces Theme.swift has no token for yet.
/// Theme.swift keeps the app-wide tokens; these are used by the token card, which is a dark physical object in both
/// appearances, so most of its colours do not change with the system appearance.
enum Brand {
    static let charcoal = hex(0x1D1B1B)
    /// The card's top edge, a few percent lighter than charcoal.
    static let charcoalLift = hex(0x2B2827)
    static let linen = hex(0xF3EEE4)
    /// Embroidery red as sewn on linen. Deep crimson, never orange.
    static let red = hex(0xA3262A)
    /// Red that stays readable as text on charcoal (4.7:1), for warnings on the card.
    static let redOnCharcoal = hex(0xE05A52)
    /// Gold thread on charcoal (6.6:1 as text).
    static let gold = hex(0xC99A2E)
    /// Gold sewn on linen, a shade deeper so it still reads as thread against the light ground.
    static let goldOnLinen = hex(0xA87C1C)
    static let wool = hex(0x6E6259)
    /// The card's shadow: charcoal in light mode, pure black in dark mode where charcoal would vanish.
    static let cardShadow = Color.dynamic(light: 0x1D1B1B, dark: 0x000000)
    /// A hairline around the card in dark mode, so it separates from the dark canvas.
    static let cardEdge = Color(nsColor: NSColor(name: nil) { a in
        a.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? NSColor(srgbRed: 0.95, green: 0.93, blue: 0.89, alpha: 0.10) : .clear
    })

    private static func hex(_ v: UInt32) -> Color {
        Color(.sRGB, red: Double(v >> 16 & 0xFF) / 255, green: Double(v >> 8 & 0xFF) / 255, blue: Double(v & 0xFF) / 255)
    }
}
