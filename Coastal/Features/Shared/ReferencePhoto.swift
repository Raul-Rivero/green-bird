import SwiftUI
import UIKit

/// Renders a bundled reference image by name, or a themed placeholder if the
/// asset is missing.
struct ReferencePhoto: View {
    let name: String
    var height: CGFloat = 160

    var body: some View {
        // The photo is an overlay so its uncropped size can't affect layout or taps.
        Theme.oceanTeal.opacity(0.12)
            .frame(maxWidth: .infinity)
            .frame(height: height)
            .overlay {
                if let image = UIImage(named: name) {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .allowsHitTesting(false)
                } else {
                    Image(systemName: "photo")
                        .font(.system(size: 32))
                        .foregroundStyle(Theme.oceanTeal.opacity(0.5))
                }
            }
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .accessibilityHidden(true)
    }
}
