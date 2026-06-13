import XCTest
@testable import CoastalCore

final class SmokeTests: XCTestCase {
    func testBundledContentLoads() throws {
        let bundle = try ContentBundle.loadBundled()
        XCTAssertFalse(bundle.species.isEmpty)
        XCTAssertFalse(bundle.protocols.isEmpty)
    }
}
