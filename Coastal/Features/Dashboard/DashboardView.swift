import SwiftUI

struct DashboardView: View {
    @State private var showSettings = false

    var body: some View {
        PlaceholderScreen(
            title: "Home",
            systemImage: "house.fill",
            message: "Your assigned tasks and a quick way to report a sighting will appear here."
        )
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showSettings = true
                } label: {
                    Image(systemName: "gearshape.fill")
                }
                .accessibilityLabel("Settings")
            }
        }
        .sheet(isPresented: $showSettings) {
            SettingsView()
        }
    }
}
