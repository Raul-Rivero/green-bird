import SwiftUI
import CoastalCore

private struct AuthProviderKey: EnvironmentKey {
    static let defaultValue: any AuthProvider = StubAuthProvider()
}

private struct ProfileProviderKey: EnvironmentKey {
    static let defaultValue: any ProfileProvider = StubProfileProvider()
}

private struct ContentBundleKey: EnvironmentKey {
    static let defaultValue: ContentBundle =
        (try? ContentBundle.loadBundled()) ?? ContentBundle(species: [], protocols: [])
}

extension EnvironmentValues {
    /// Sign-in / session seam. Stub now, Supabase in Plan 3.
    var authProvider: any AuthProvider {
        get { self[AuthProviderKey.self] }
        set { self[AuthProviderKey.self] = newValue }
    }

    /// Profile + assigned-tasks seam. Stub now, Supabase in Plan 3.
    var profileProvider: any ProfileProvider {
        get { self[ProfileProviderKey.self] }
        set { self[ProfileProviderKey.self] = newValue }
    }

    /// Bundled reference content (species + expert protocols).
    var contentBundle: ContentBundle {
        get { self[ContentBundleKey.self] }
        set { self[ContentBundleKey.self] = newValue }
    }
}
