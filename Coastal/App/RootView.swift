import SwiftUI

/// Identifies each dock tab so screens can switch tabs programmatically.
enum Tab: Hashable { case home, guide, report, assistant, log }

/// The five-tab dock. Settings is reached from the Home toolbar, not a dock slot.
struct RootView: View {
    @State private var selection: Tab = .home

    var body: some View {
        TabView(selection: $selection) {
            NavigationStack { DashboardView(selection: $selection) }
                .tabItem { Label("Home", systemImage: "house.fill") }
                .tag(Tab.home)

            NavigationStack { EncyclopediaView() }
                .tabItem { Label("Guide", systemImage: "book.fill") }
                .tag(Tab.guide)

            NavigationStack { ReportView(selection: $selection) }
                .tabItem { Label("Report", systemImage: "plus.circle.fill") }
                .tag(Tab.report)

            NavigationStack { AssistantView() }
                .tabItem { Label("Assistant", systemImage: "bubble.left.and.bubble.right.fill") }
                .tag(Tab.assistant)

            NavigationStack { SightingsView() }
                .tabItem { Label("Log", systemImage: "list.bullet.rectangle.fill") }
                .tag(Tab.log)
        }
        .tint(Theme.oceanTeal)
        .tabBarMinimizeBehavior(.onScrollDown)
    }
}
