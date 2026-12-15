import XCTest
import SwiftData
import CoastalCore
@testable import Coastal

final class SightingsViewModelTests: XCTestCase {
    @MainActor
    private func inMemoryContext() throws -> ModelContext {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(
            for: SightingRecord.self, VolunteerTaskRecord.self, UserProfileRecord.self,
            configurations: config
        )
        return ModelContext(container)
    }

    @MainActor
    func testLoadSortsNewestFirst() throws {
        let context = try inMemoryContext()
        let older = Sighting(speciesID: "a", condition: .unknown, notes: "",
                             timestamp: Date(timeIntervalSince1970: 1000))
        let newer = Sighting(speciesID: "b", condition: .unknown, notes: "",
                             timestamp: Date(timeIntervalSince1970: 2000))
        context.insert(SightingRecord(from: older))
        context.insert(SightingRecord(from: newer))
        try context.save()

        let model = SightingsViewModel()
        model.load(context: context, userID: nil)
        XCTAssertEqual(model.sightings.first?.speciesID, "b")
        XCTAssertEqual(model.sightings.count, 2)
    }

    @MainActor
    func testEmptyByDefault() throws {
        let context = try inMemoryContext()
        let model = SightingsViewModel()
        model.load(context: context, userID: nil)
        XCTAssertTrue(model.sightings.isEmpty)
    }
}
