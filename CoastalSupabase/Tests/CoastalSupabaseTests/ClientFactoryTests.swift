import XCTest
import Supabase
@testable import CoastalSupabase

final class ClientFactoryTests: XCTestCase {
    // NOTE: SupabaseClient.supabaseURL is internal in supabase-swift 2.48.0.
    // We verify the URL was wired correctly via storage.configuration.url,
    // which the SDK sets to supabaseURL + "/storage/v1" — a public property.
    func testMakesClientWithGivenURL() {
        let baseURL = URL(string: "https://example.supabase.co")!
        let client = SupabaseClientFactory.make(url: baseURL, anonKey: "anon-key")
        XCTAssertEqual(
            client.storage.configuration.url.absoluteString,
            "https://example.supabase.co/storage/v1",
            "Expected storage URL to be derived from the provided base URL"
        )
    }
}
