import SwiftUI

/// A themed "coming soon" screen used by every section until Plan 3 fills it in.
struct PlaceholderScreen: View {
    let title: String
    let systemImage: String
    let message: String

    var body: some View {
        ZStack {
            Theme.sand.ignoresSafeArea()
            VStack(spacing: 16) {
                Image(systemName: systemImage)
                    .font(.system(size: 52))
                    .foregroundStyle(Theme.oceanTeal)
                    .accessibilityHidden(true)
                Text(title)
                    .font(AppFont.title)
                    .foregroundStyle(.primary)
                Text(message)
                    .font(AppFont.body)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .padding(32)
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }
}
