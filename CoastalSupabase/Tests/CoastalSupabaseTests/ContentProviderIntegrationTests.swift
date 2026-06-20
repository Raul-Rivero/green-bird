import XCTest
import Supabase
import CoastalCore
@testable import CoastalSupabase

final class ContentProviderIntegrationTests: XCTestCase {
    func testFetchContentAndVersion() async throws {
        let env = ProcessInfo.processInfo.environment
        try XCTSkipUnless(env["SUPABASE_URL"] != nil && env["SUPABASE_ANON_KEY"] != nil
                          && env["SUPABASE_TEST_EMAIL"] != nil && env["SUPABASE_TEST_PASSWORD"] != nil,
                          "Live env/credentials not set")
        let client = SupabaseClientFactory.make(url: URL(string: env["SUPABASE_URL"]!)!,
                                                anonKey: env["SUPABASE_ANON_KEY"]!)
        let auth = SupabaseAuthProvider(client: client)
        _ = try await auth.signIn(email: env["SUPABASE_TEST_EMAIL"]!,
                                  password: env["SUPABASE_TEST_PASSWORD"]!)
        let content = SupabaseContentProvider(client: client)
        let version = try await content.currentVersion()
        XCTAssertGreaterThanOrEqual(version, 1)
        let bundle = try await content.fetchContent()
        XCTAssertFalse(bundle.species.isEmpty)
        XCTAssertFalse(bundle.protocols.isEmpty)
        await auth.signOut()
    }
}
