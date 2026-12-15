import SwiftUI
import SwiftData
import Network
import CoastalCore

struct AppRootView: View {
    @Environment(\.authProvider) private var auth
    @Environment(\.contentProvider) private var contentProvider
    @Environment(\.sightingUploader) private var uploader
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var scenePhase

    @State private var session: AuthSession?
    @State private var didCheck = false
    @State private var contentBundle = ContentBundle(species: [], protocols: [])
    @State private var contentStore = ContentStore()

    var body: some View {
        Group {
            if !didCheck {
                ProgressView().task {
                    // Both read local storage only, so launch never waits for signal.
                    session = await auth.currentSession()
                    contentBundle = contentStore.localBundle()
                    didCheck = true
                }
            } else if let session {
                RootView()
                    .environment(\.contentBundle, contentBundle)
                    .environment(\.currentUserID, session.userID)
                    .environment(\.onSignOut, { self.session = nil })
                    .task(id: session.userID) { await refreshWheneverOnline(userID: session.userID) }
                    .onChange(of: scenePhase) { _, phase in
                        guard phase == .active else { return }
                        Task { await sync(userID: session.userID) }
                    }
            } else {
                SignInView(onSignedIn: { session = $0 })
            }
        }
    }

    /// Uploads reports and updates content now if online, and each time signal returns.
    private func refreshWheneverOnline(userID: UUID) async {
        for await path in NWPathMonitor() where path.status == .satisfied {
            await sync(userID: userID)
            contentBundle = await contentStore.resolvedBundle(using: contentProvider)
        }
    }

    private func sync(userID: UUID) async {
        await SyncCoordinator.syncPending(context: context, uploader: uploader, userID: userID)
    }
}
