import SwiftUI

struct EncyclopediaView: View {
    @Environment(\.contentBundle) private var contentBundle

    var body: some View {
        PlaceholderScreen(
            title: "Guide",
            systemImage: "book.fill",
            message: "Browse \(contentBundle.species.count) South Florida species. Detail pages arrive in Plan 3."
        )
    }
}
