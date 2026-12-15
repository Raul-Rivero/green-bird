import SwiftUI
import CoastalCore

/// The beach palette, defined once and applied across all sections.
enum Theme {
    // Surfaces & brand
    static let sand = adaptive(light: "#f4ecd8", dark: "#1d1a14")
    static let surface = adaptive(light: "#ffffff", dark: "#2b2720")
    static let oceanTeal = adaptive(light: "#1b7a8c", dark: "#2f97ab")
    static let conservationGreen = Color(hex: "#3fa34d")

    // Urgency framing (driven by UrgencyLevel)
    static let urgent = Color(hex: "#c0392b")
    static let caution = Color(hex: "#d4a017")
    static let info = oceanTeal

    private static func adaptive(light: String, dark: String) -> Color {
        Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor(Color(hex: dark)) : UIColor(Color(hex: light)) })
    }

    /// Maps an expert protocol's urgency to its banner color.
    static func color(for urgency: UrgencyLevel) -> Color {
        switch urgency {
        case .urgent: return urgent
        case .caution: return caution
        case .info: return info
        }
    }

    /// Human-readable label for an urgency level.
    static func label(for urgency: UrgencyLevel) -> String {
        switch urgency {
        case .urgent: return "Urgent"
        case .caution: return "Caution"
        case .info: return "Info"
        }
    }

    /// SF Symbol matching an urgency level.
    static func symbol(for urgency: UrgencyLevel) -> String {
        switch urgency {
        case .urgent: return "exclamationmark.octagon.fill"
        case .caution: return "exclamationmark.triangle.fill"
        case .info: return "info.circle.fill"
        }
    }

    /// Title-cased display name for a species category.
    static func displayName(for category: SpeciesCategory) -> String {
        category.rawValue.prefix(1).uppercased() + category.rawValue.dropFirst()
    }

    /// Title-cased display name for a condition.
    static func displayName(for condition: Condition) -> String {
        condition.rawValue.prefix(1).uppercased() + condition.rawValue.dropFirst()
    }
}

/// Shared rounded typography scale.
enum AppFont {
    static let largeTitle = Font.system(.largeTitle, design: .rounded).weight(.bold)
    static let title = Font.system(.title2, design: .rounded).weight(.semibold)
    static let body = Font.system(.body, design: .rounded)
    static let caption = Font.system(.caption, design: .rounded)
}
