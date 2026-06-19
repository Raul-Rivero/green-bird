import SwiftUI
import UIKit

/// Renders a bundled reference image by name, or a themed placeholder if the
/// asset is missing (no reference photos are bundled yet — see Plan 3 notes).
struct ReferencePhoto: View {
    let name: String
    var height: CGFloat = 160

    var body: some View {
        Group {
            if let image = UIImage(named: name) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                ZStack {
                    Theme.oceanTeal.opacity(0.12)
                    Image(systemName: "photo")
                        .font(.system(size: 32))
                        .foregroundStyle(Theme.oceanTeal.opacity(0.5))
                }
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: height)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .accessibilityHidden(true)
    }
}
