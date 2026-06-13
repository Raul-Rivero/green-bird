import SwiftUI

extension Color {
    /// Parses a 6-digit RGB hex string ("#1b7a8c" or "1b7a8c") into sRGB
    /// components in the 0...1 range. Unparseable input yields black.
    static func rgbComponents(hex: String) -> (red: Double, green: Double, blue: Double) {
        var string = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        if string.hasPrefix("#") { string.removeFirst() }
        guard string.count == 6 else { return (0, 0, 0) }
        var value: UInt64 = 0
        Scanner(string: string).scanHexInt64(&value)
        let red = Double((value & 0xFF0000) >> 16) / 255
        let green = Double((value & 0x00FF00) >> 8) / 255
        let blue = Double(value & 0x0000FF) / 255
        return (red, green, blue)
    }

    /// Creates an sRGB color from a 6-digit hex string.
    init(hex: String) {
        let c = Color.rgbComponents(hex: hex)
        self = Color(.sRGB, red: c.red, green: c.green, blue: c.blue, opacity: 1)
    }
}
