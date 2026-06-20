import XCTest
@testable import CoastalCore

final class ContentProviderTests: XCTestCase {
    func testBundledProviderReturnsVersionZero() async throws {
        let provider = BundledContentProvider()
        let v = try await provider.currentVersion()
        XCTAssertEqual(v, 0)
    }

    func testBundledProviderReturnsBundledContent() async throws {
        let provider = BundledContentProvider()
        let bundle = try await provider.fetchContent()
        let expected = try ContentBundle.loadBundled()
        XCTAssertEqual(bundle.species.count, expected.species.count)
        XCTAssertEqual(bundle.protocols.count, expected.protocols.count)
    }
}
