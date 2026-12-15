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

private struct SightingUploaderKey: EnvironmentKey {
    static let defaultValue: any SightingUploader = LocalSightingUploader()
}

private struct SpeciesClassifierKey: EnvironmentKey {
    static let defaultValue: any SpeciesClassifier = NoopSpeciesClassifier()
}

private struct ContentProviderKey: EnvironmentKey {
    static let defaultValue: any ContentProvider = BundledContentProvider()
}

private struct OnSignOutKey: EnvironmentKey {
    static let defaultValue: @MainActor () -> Void = {}
}

private struct CurrentUserIDKey: EnvironmentKey {
    static let defaultValue: UUID? = nil
}

extension EnvironmentValues {
    /// The signed-in volunteer; scopes the log, pending count and uploads to them.
    var currentUserID: UUID? {
        get { self[CurrentUserIDKey.self] }
        set { self[CurrentUserIDKey.self] = newValue }
    }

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

    /// Sighting upload seam. Local no-op now, Supabase in Plan 4.
    var sightingUploader: any SightingUploader {
        get { self[SightingUploaderKey.self] }
        set { self[SightingUploaderKey.self] = newValue }
    }

    /// Photo → species candidates seam. No-op now, Core ML in Phase 2.
    var speciesClassifier: any SpeciesClassifier {
        get { self[SpeciesClassifierKey.self] }
        set { self[SpeciesClassifierKey.self] = newValue }
    }

    /// Encyclopedia content provider. Bundled default; swap for Supabase in Task 12/13.
    var contentProvider: any ContentProvider {
        get { self[ContentProviderKey.self] }
        set { self[ContentProviderKey.self] = newValue }
    }

    /// Callback invoked when the user signs out; clears the active session in AppRootView.
    var onSignOut: @MainActor () -> Void {
        get { self[OnSignOutKey.self] }
        set { self[OnSignOutKey.self] = newValue }
    }
}
