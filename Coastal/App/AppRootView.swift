import SwiftUI
import CoastalCore

struct AppRootView: View {
    @Environment(\.authProvider) private var auth
    @Environment(\.contentProvider) private var contentProvider

    @State private var session: AuthSession?
    @State private var didCheck = false
    @State private var contentBundle = ContentBundle(species: [], protocols: [])
    @State private var contentStore = ContentStore()

    var body: some View {
        Group {
            if !didCheck {
                ProgressView().task {
                    session = await auth.currentSession()
                    contentBundle = await contentStore.resolvedBundle(using: contentProvider)
                    didCheck = true
                }
            } else if session == nil {
                SignInView(onSignedIn: { newSession in
                    session = newSession
                    Task { contentBundle = await contentStore.resolvedBundle(using: contentProvider) }
                })
            } else {
                RootView()
                    .environment(\.contentBundle, contentBundle)
                    .environment(\.onSignOut, { session = nil })
            }
        }
    }
}
