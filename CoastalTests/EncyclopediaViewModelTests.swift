import XCTest
import CoastalCore
@testable import Coastal

final class EncyclopediaViewModelTests: XCTestCase {
    private let bundle = try! ContentBundle.loadBundled()

    @MainActor
    func testAllFilterReturnsEverySpecies() {
        let model = EncyclopediaViewModel()
        model.configure(bundle: bundle)
        model.selectedCategory = nil
        XCTAssertEqual(model.visibleSpecies.count, bundle.species.count)
    }

    @MainActor
    func testCategoryFilterNarrows() {
        let model = EncyclopediaViewModel()
        model.configure(bundle: bundle)
        model.selectedCategory = .coral
        XCTAssertTrue(model.visibleSpecies.allSatisfy { $0.category == .coral })
        XCTAssertFalse(model.visibleSpecies.isEmpty)
    }

    @MainActor
    func testAvailableCategoriesAreOnlyThosePresent() {
        let model = EncyclopediaViewModel()
        model.configure(bundle: bundle)
        // Bundled content has turtle, manatee, coral, invasive.
        XCTAssertTrue(model.availableCategories.contains(.coral))
        XCTAssertFalse(model.availableCategories.contains(.bird))
    }

    @MainActor
    func testCoralIsSortedFirst() {
        let model = EncyclopediaViewModel()
        model.configure(bundle: bundle)
        XCTAssertEqual(model.availableCategories.first, .coral)
    }
}
