import XCTest
import SwiftUI
import CoastalCore
@testable import Coastal

final class ThemeTests: XCTestCase {
    func testColorForUrgencyIsDistinct() {
        XCTAssertEqual(Theme.color(for: .urgent), Theme.urgent)
        XCTAssertEqual(Theme.color(for: .caution), Theme.caution)
        XCTAssertEqual(Theme.color(for: .info), Theme.info)
    }

    func testLabelForUrgency() {
        XCTAssertEqual(Theme.label(for: .urgent), "Urgent")
        XCTAssertEqual(Theme.label(for: .caution), "Caution")
        XCTAssertEqual(Theme.label(for: .info), "Info")
    }

    func testDisplayNameForCategory() {
        XCTAssertEqual(Theme.displayName(for: SpeciesCategory.invasive), "Invasive")
        XCTAssertEqual(Theme.displayName(for: SpeciesCategory.coral), "Coral")
    }

    func testDisplayNameForCondition() {
        XCTAssertEqual(Theme.displayName(for: Condition.nesting), "Nesting")
    }
}
