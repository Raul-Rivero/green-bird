import XCTest
@testable import Coastal

final class GlassChipTests: XCTestCase {
    func testStoresTitleAndSelection() {
        let chip = GlassChip(title: "Turtles", isSelected: true) {}
        XCTAssertEqual(chip.title, "Turtles")
        XCTAssertTrue(chip.isSelected)
    }

    func testActionFires() {
        var tapped = 0
        let chip = GlassChip(title: "All", isSelected: false) { tapped += 1 }
        chip.action()
        XCTAssertEqual(tapped, 1)
    }
}
