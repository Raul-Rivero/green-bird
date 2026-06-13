import SwiftUI

/// The five-tab dock. Settings is reached from the Home toolbar, not a dock slot.
struct RootView: View {
    var body: some View {
        TabView {
            NavigationStack { DashboardView() }
                .tabItem { Label("Home", systemImage: "house.fill") }

            NavigationStack { EncyclopediaView() }
                .tabItem { Label("Guide", systemImage: "book.fill") }

            NavigationStack { ReportView() }
                .tabItem { Label("Report", systemImage: "plus.circle.fill") }

            NavigationStack { AssistantView() }
                .tabItem { Label("Assistant", systemImage: "bubble.left.and.bubble.right.fill") }

            NavigationStack { SightingsView() }
                .tabItem { Label("Log", systemImage: "list.bullet.rectangle.fill") }
        }
        .tint(Theme.oceanTeal)
    }
}
