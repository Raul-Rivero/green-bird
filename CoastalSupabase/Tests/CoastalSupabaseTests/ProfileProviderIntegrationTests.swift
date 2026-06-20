import XCTest
import Supabase
import CoastalCore
@testable import CoastalSupabase

final class ProfileProviderIntegrationTests: XCTestCase {
    func testFetchProfileAndTasksForSignedInUser() async throws {
        let env = ProcessInfo.processInfo.environment
        try XCTSkipUnless(env["SUPABASE_URL"] != nil && env["SUPABASE_ANON_KEY"] != nil
                          && env["SUPABASE_TEST_EMAIL"] != nil && env["SUPABASE_TEST_PASSWORD"] != nil,
                          "Live env/credentials not set")
        let client = SupabaseClientFactory.make(url: URL(string: env["SUPABASE_URL"]!)!,
                                                anonKey: env["SUPABASE_ANON_KEY"]!)
        let auth = SupabaseAuthProvider(client: client)
        let session = try await auth.signIn(email: env["SUPABASE_TEST_EMAIL"]!,
                                            password: env["SUPABASE_TEST_PASSWORD"]!)
        let profiles = SupabaseProfileProvider(client: client)
        let profile = try await profiles.profile(for: session.userID)
        XCTAssertFalse(profile.displayName.isEmpty)
        let tasks = try await profiles.assignedTasks(for: session.userID)
        XCTAssertTrue(tasks.allSatisfy { $0.assignedToUserID == session.userID })
        await auth.signOut()
    }
}
