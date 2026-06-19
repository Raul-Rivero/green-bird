import XCTest
@testable import Coastal

final class CoordinateParsingTests: XCTestCase {
    func testParsesCommaSeparatedPair() {
        let c = CoordinateParsing.parse("25.71, -80.16")
        XCTAssertEqual(c?.latitude ?? 0, 25.71, accuracy: 0.0001)
        XCTAssertEqual(c?.longitude ?? 0, -80.16, accuracy: 0.0001)
    }

    func testParsesWithoutSpace() {
        let c = CoordinateParsing.parse("25.71,-80.16")
        XCTAssertNotNil(c)
    }

    func testRejectsOutOfRangeLatitude() {
        XCTAssertNil(CoordinateParsing.parse("120.0, -80.0"))
    }

    func testRejectsOutOfRangeLongitude() {
        XCTAssertNil(CoordinateParsing.parse("25.0, 200.0"))
    }

    func testRejectsGarbage() {
        XCTAssertNil(CoordinateParsing.parse("not coordinates"))
    }

    func testRejectsSingleNumber() {
        XCTAssertNil(CoordinateParsing.parse("25.71"))
    }
}
