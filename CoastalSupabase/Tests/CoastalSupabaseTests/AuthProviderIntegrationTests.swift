import XCTest
import Supabase
import CoastalCore
@testable import CoastalSupabase

final class AuthProviderIntegrationTests: XCTestCase {
    private func liveClient() throws -> SupabaseClient {
        let env = ProcessInfo.processInfo.environment
        let urlStr = env["SUPABASE_URL"]; let key = env["SUPABASE_ANON_KEY"]
        try XCTSkipUnless(urlStr != nil && key != nil, "Live Supabase env not set")
        return SupabaseClientFactory.make(url: URL(string: urlStr!)!, anonKey: key!)
    }

    func testSignInThenSessionThenSignOut() async throws {
        let env = ProcessInfo.processInfo.environment
        try XCTSkipUnless(env["SUPABASE_TEST_EMAIL"] != nil && env["SUPABASE_TEST_PASSWORD"] != nil,
                          "Live test credentials not set")
        let provider = SupabaseAuthProvider(client: try liveClient())
        let session = try await provider.signIn(email: env["SUPABASE_TEST_EMAIL"]!,
                                                password: env["SUPABASE_TEST_PASSWORD"]!)
        XCTAssertFalse(session.token.isEmpty)
        let cached = await provider.currentSession()
        XCTAssertEqual(cached?.userID, session.userID)
        await provider.signOut()
        let after = await provider.currentSession()
        XCTAssertNil(after)
    }
}
