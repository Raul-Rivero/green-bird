import SwiftUI
import CoastalCore

/// The beach palette, defined once and applied across all sections.
enum Theme {
    // Surfaces & brand
    static let sand = Color(hex: "#f4ecd8")
    static let oceanTeal = Color(hex: "#1b7a8c")
    static let conservationGreen = Color(hex: "#3fa34d")

    // Urgency framing (driven by UrgencyLevel)
    static let urgent = Color(hex: "#c0392b")
    static let caution = Color(hex: "#d4a017")
    static let info = oceanTeal

    /// Maps an expert protocol's urgency to its banner color.
    static func color(for urgency: UrgencyLevel) -> Color {
        switch urgency {
        case .urgent: return urgent
        case .caution: return caution
        case .info: return info
        }
    }
}

/// Shared rounded typography scale.
enum AppFont {
    static let largeTitle = Font.system(.largeTitle, design: .rounded).weight(.bold)
    static let title = Font.system(.title2, design: .rounded).weight(.semibold)
    static let body = Font.system(.body, design: .rounded)
    static let caption = Font.system(.caption, design: .rounded)
}
