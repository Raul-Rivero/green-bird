import SwiftUI
import CoastalCore

/// A colored pill conveying an expert protocol's urgency level.
struct UrgencyBadge: View {
    let urgency: UrgencyLevel

    var body: some View {
        Label(Theme.label(for: urgency), systemImage: Theme.symbol(for: urgency))
            .font(AppFont.caption.weight(.semibold))
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .foregroundStyle(.white)
            .background(Theme.color(for: urgency), in: Capsule())
            .accessibilityLabel("Urgency: \(Theme.label(for: urgency))")
    }
}
