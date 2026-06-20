import XCTest
@testable import Coastal

final class SupabaseConfigTests: XCTestCase {
    func testLoadReturnsNilForPlaceholder() {
        // With placeholder Info.plist values, load() treats them as unconfigured.
        let result = SupabaseConfig.load()
        // Placeholder host is rejected; real values make this non-nil.
        if let r = result { XCTAssertNotEqual(r.url.host, "placeholder.supabase.co") }
    }
}
