import Foundation

/// An authenticated volunteer session. Cached locally so the app works offline.
public struct AuthSession: Codable, Equatable, Sendable {
    public let userID: UUID
    public let token: String

    public init(userID: UUID, token: String) {
        self.userID = userID
        self.token = token
    }
}

/// Sign-in / session seam. Implemented by a stub now, Supabase in Plan 3.
public protocol AuthProvider: Sendable {
    /// The cached session, if the volunteer is signed in. Works offline.
    func currentSession() async -> AuthSession?
    /// Authenticates online. Throws on invalid credentials or network failure.
    func signIn(email: String, password: String) async throws -> AuthSession
    /// Clears the cached session.
    func signOut() async
}
