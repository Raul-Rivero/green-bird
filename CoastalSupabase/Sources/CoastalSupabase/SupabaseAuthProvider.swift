import Foundation
import Supabase
import CoastalCore

public struct SupabaseAuthProvider: AuthProvider {
    private let client: SupabaseClient

    public init(client: SupabaseClient) { self.client = client }

    public func currentSession() async -> AuthSession? {
        // The stored session, even if its token has expired: `auth.session` would need
        // the network to refresh it and lock volunteers out offline. Requests refresh
        // the token themselves, and the SDK deletes the session if the server revokes it.
        guard let session = client.auth.currentSession else { return nil }
        return AuthSession(userID: session.user.id, token: session.accessToken)
    }

    public func signIn(email: String, password: String) async throws -> AuthSession {
        let session = try await client.auth.signIn(email: email, password: password)
        return AuthSession(userID: session.user.id, token: session.accessToken)
    }

    public func signOut() async {
        try? await client.auth.signOut()
    }
}
