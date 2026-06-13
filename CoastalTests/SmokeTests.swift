import XCTest
import CoastalCore
@testable import Coastal

final class SmokeTests: XCTestCase {
    func testCoastalCoreIsLinked() throws {
        let bundle = try ContentBundle.loadBundled()
        XCTAssertFalse(bundle.species.isEmpty)
    }
}
