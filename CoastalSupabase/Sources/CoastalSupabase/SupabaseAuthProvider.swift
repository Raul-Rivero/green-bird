import Foundation
import Supabase
import CoastalCore

public struct SupabaseAuthProvider: AuthProvider {
    private let client: SupabaseClient

    public init(client: SupabaseClient) { self.client = client }

    public func currentSession() async -> AuthSession? {
        guard let session = try? await client.auth.session else { return nil }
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
