import SwiftUI
import SwiftData
import CoastalCore
import CoastalSupabase

@main
struct CoastalApp: App {
    let modelContainer: ModelContainer

    private let auth: any AuthProvider
    private let profiles: any ProfileProvider
    private let uploader: any SightingUploader
    private let content: any ContentProvider
    private let photoStore = PhotoStore()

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

        if let cfg = SupabaseConfig.load() {
            let client = SupabaseClientFactory.make(url: cfg.url, anonKey: cfg.anonKey)
            let authProvider = SupabaseAuthProvider(client: client)
            auth = authProvider
            profiles = SupabaseProfileProvider(client: client)
            uploader = SupabaseSightingUploader(
                client: client,
                reporterUserID: { await authProvider.currentSession()?.userID },
                photos: photoStore)
            content = SupabaseContentProvider(client: client)
        } else {
            auth = StubAuthProvider()
            profiles = StubProfileProvider()
            uploader = LocalSightingUploader()
            content = BundledContentProvider()
        }
    }

    var body: some Scene {
        WindowGroup {
            AppRootView()
                .environment(\.authProvider, auth)
                .environment(\.profileProvider, profiles)
                .environment(\.sightingUploader, uploader)
                .environment(\.speciesClassifier, NoopSpeciesClassifier())
                .environment(\.contentProvider, content)
        }
        .modelContainer(modelContainer)
    }
}
