import SwiftUI
import SwiftData
import CoastalCore

struct SightingsView: View {
    @Environment(\.contentBundle) private var contentBundle
    @Environment(\.modelContext) private var context
    @Environment(\.currentUserID) private var userID
    @State private var model = SightingsViewModel()

    var body: some View {
        ZStack {
            Theme.sand.ignoresSafeArea()
            if model.sightings.isEmpty {
                ContentUnavailableView(
                    "No sightings yet",
                    systemImage: "list.bullet.rectangle",
                    description: Text("Reports you save will appear here.")
                )
            } else {
                List {
                    ForEach(model.sightings) { sighting in
                        NavigationLink(value: sighting) {
                            row(sighting)
                        }
                    }
                }
                .scrollContentBackground(.hidden)
            }
        }
        .navigationTitle("My Sightings")
        .navigationDestination(for: Sighting.self) { SightingDetailView(sighting: $0) }
        .onAppear { model.load(context: context, userID: userID) }
        .onReceive(NotificationCenter.default.publisher(for: .sightingsDidSync)) { _ in
            model.load(context: context, userID: userID)
        }
    }

    private func row(_ sighting: Sighting) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                if let id = sighting.speciesID, let species = contentBundle.species(withID: id) {
                    Text(species.commonName).font(AppFont.body.weight(.semibold))
                } else {
                    Text("Unidentified").font(AppFont.body.weight(.semibold))
                }
                Text(sighting.timestamp.formatted(date: .abbreviated, time: .shortened))
                    .font(AppFont.caption).foregroundStyle(.secondary)
            }
            Spacer()
            syncBadge(sighting.syncStatus)
        }
    }

    @ViewBuilder private func syncBadge(_ status: SyncStatus) -> some View {
        switch status {
        case .synced:
            Label("Synced", systemImage: "checkmark.icloud.fill")
                .font(AppFont.caption).foregroundStyle(Theme.conservationGreen)
        case .failed:
            Label("Will retry", systemImage: "exclamationmark.icloud.fill")
                .font(AppFont.caption).foregroundStyle(.secondary)
        case .pending, .syncing:
            Label("Pending", systemImage: "arrow.triangle.2.circlepath")
                .font(AppFont.caption).foregroundStyle(.secondary)
        }
    }
}
