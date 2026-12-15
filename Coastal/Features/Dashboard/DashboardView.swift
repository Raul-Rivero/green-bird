import SwiftUI
import SwiftData
import CoastalCore

struct DashboardView: View {
    @Binding var selection: Tab

    @Environment(\.authProvider) private var authProvider
    @Environment(\.profileProvider) private var profileProvider
    @Environment(\.modelContext) private var context

    @Environment(\.currentUserID) private var userID

    @State private var model = DashboardViewModel()
    @State private var showSettings = false

    var body: some View {
        ZStack {
            Theme.sand.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text(model.greeting)
                        .font(AppFont.largeTitle)
                    if let org = model.profile?.organizationName {
                        Text(org)
                            .font(AppFont.caption)
                            .foregroundStyle(.secondary)
                    }

                    if model.isOffline {
                        Label("Offline — showing saved data", systemImage: "wifi.slash")
                            .font(AppFont.caption)
                            .foregroundStyle(.secondary)
                    }

                    reportButton

                    if model.pendingSyncCount > 0 {
                        Card {
                            Label("\(model.pendingSyncCount) report(s) waiting to sync",
                                  systemImage: "arrow.triangle.2.circlepath")
                                .font(AppFont.body)
                                .foregroundStyle(Theme.oceanTeal)
                        }
                    }

                    Text("Today's tasks")
                        .font(AppFont.title)

                    if model.pendingTasks.isEmpty {
                        Card {
                            Text("No tasks assigned right now.")
                                .foregroundStyle(.secondary)
                        }
                    } else {
                        ForEach(model.pendingTasks) { task in
                            taskCard(task)
                        }
                    }
                }
                .padding(20)
            }
        }
        .navigationTitle("Home")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { showSettings = true } label: {
                    Image(systemName: "gearshape.fill")
                }
                .accessibilityLabel("Settings")
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .sightingsDidSync)) { _ in
            model.refreshPendingCount(context: context, userID: userID)
        }
        .sheet(isPresented: $showSettings) { SettingsView() }
        .task {
            await model.load(auth: authProvider, profile: profileProvider, context: context)
        }
    }

    private var reportButton: some View {
        Button {
            selection = .report
        } label: {
            Label("Report a sighting", systemImage: "plus.circle.fill")
                .font(AppFont.title)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
        }
        .buttonStyle(.glassProminent)
        .tint(Theme.conservationGreen)
    }

    private func taskCard(_ task: VolunteerTask) -> some View {
        Card {
            VStack(alignment: .leading, spacing: 6) {
                Text(task.title).font(AppFont.body.weight(.semibold))
                Text(task.detail).font(AppFont.caption).foregroundStyle(.secondary)
                Label(task.locationName, systemImage: "mappin.and.ellipse")
                    .font(AppFont.caption).foregroundStyle(Theme.oceanTeal)
                Text("Due \(task.dueDate.formatted(date: .abbreviated, time: .omitted))")
                    .font(AppFont.caption).foregroundStyle(.secondary)
            }
        }
    }
}
