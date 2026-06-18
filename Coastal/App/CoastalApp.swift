import SwiftUI
import SwiftData
import CoastalCore

@main
struct CoastalApp: App {
    let modelContainer: ModelContainer

    init() {
        do {
            modelContainer = try ModelContainer(
                for: SightingRecord.self,
                VolunteerTaskRecord.self,
                UserProfileRecord.self
            )
        } catch {
            fatalError("Failed to create the SwiftData ModelContainer: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(\.authProvider, StubAuthProvider())
                .environment(\.profileProvider, StubProfileProvider())
                .environment(\.sightingUploader, LocalSightingUploader())
                .environment(\.speciesClassifier, NoopSpeciesClassifier())
                .environment(\.contentBundle, Self.loadedContentBundle())
        }
        .modelContainer(modelContainer)
    }

    /// Loads bundled content once; falls back to empty so the app still launches.
    private static func loadedContentBundle() -> ContentBundle {
        (try? ContentBundle.loadBundled()) ?? ContentBundle(species: [], protocols: [])
    }
}
