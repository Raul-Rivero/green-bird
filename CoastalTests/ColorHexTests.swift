import XCTest
import SwiftUI
@testable import Coastal

final class ColorHexTests: XCTestCase {
    func testParsesOceanTeal() {
        let c = Color.rgbComponents(hex: "#1b7a8c")
        XCTAssertEqual(c.red, Double(0x1b) / 255, accuracy: 0.001)
        XCTAssertEqual(c.green, Double(0x7a) / 255, accuracy: 0.001)
        XCTAssertEqual(c.blue, Double(0x8c) / 255, accuracy: 0.001)
    }

    func testLeadingHashIsOptional() {
        let withHash = Color.rgbComponents(hex: "#3fa34d")
        let without = Color.rgbComponents(hex: "3fa34d")
        XCTAssertEqual(withHash.red, without.red, accuracy: 0.0001)
        XCTAssertEqual(withHash.green, without.green, accuracy: 0.0001)
        XCTAssertEqual(withHash.blue, without.blue, accuracy: 0.0001)
    }

    func testParsesWhite() {
        let c = Color.rgbComponents(hex: "#ffffff")
        XCTAssertEqual(c.red, 1.0, accuracy: 0.0001)
        XCTAssertEqual(c.green, 1.0, accuracy: 0.0001)
        XCTAssertEqual(c.blue, 1.0, accuracy: 0.0001)
    }
}
