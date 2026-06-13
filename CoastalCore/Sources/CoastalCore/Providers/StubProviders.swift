import Foundation

/// Sample-data `AuthProvider`. No network; always "signed in" as the sample user.
public struct StubAuthProvider: AuthProvider {
    public init() {}

    public func currentSession() async -> AuthSession? {
        SampleData.session
    }

    public func signIn(email: String, password: String) async throws -> AuthSession {
        SampleData.session
    }

    public func signOut() async {}
}

/// Sample-data `ProfileProvider`. Returns the bundled sample profile and tasks.
public struct StubProfileProvider: ProfileProvider {
    public init() {}

    /// Always returns the sample profile, regardless of `userID`.
    public func profile(for userID: UUID) async throws -> UserProfile {
        SampleData.profile
    }

    public func assignedTasks(for userID: UUID) async throws -> [VolunteerTask] {
        SampleData.tasks
    }
}
