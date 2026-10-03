import SwiftUI

/// A Liquid Glass category filter chip; selected chips are tinted ocean teal.
struct GlassChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    /// Unselected labels use fixed dark ink: chips sit over light sand even in dark mode.
    static func labelColor(isSelected: Bool) -> Color {
        isSelected ? .white : .black.opacity(0.85)
    }

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(AppFont.caption.weight(.semibold))
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .foregroundStyle(Self.labelColor(isSelected: isSelected))
                .contentShape(.capsule)
        }
        .buttonStyle(.plain)
        .glassEffect(isSelected ? .regular.tint(Theme.oceanTeal).interactive() : .regular.interactive(),
                     in: .capsule)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
