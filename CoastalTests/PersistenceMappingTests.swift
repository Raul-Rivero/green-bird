import XCTest
import SwiftData
import CoastalCore
@testable import Coastal

final class PersistenceMappingTests: XCTestCase {
    func testSightingRoundTrip() {
        let original = Sighting(
            speciesID: "loggerhead",
            condition: .nesting,
            notes: "Two fresh crawls near the dune line.",
            latitude: 25.71,
            longitude: -80.16,
            photoFilenames: ["a.jpg", "b.jpg"],
            shownProtocolID: "loggerhead-nesting",
            syncStatus: .pending
        )
        let restored = SightingRecord(from: original).toValue()
        XCTAssertEqual(restored, original)
    }

    func testSightingInsertAndFetch() throws {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: SightingRecord.self, configurations: config)
        let context = ModelContext(container)
        context.insert(SightingRecord(from: Sighting(
            speciesID: "manatee", condition: .injured, notes: "Boat strike"
        )))
        try context.save()
        let fetched = try context.fetch(FetchDescriptor<SightingRecord>())
        XCTAssertEqual(fetched.count, 1)
        XCTAssertEqual(fetched.first?.toValue().speciesID, "manatee")
        XCTAssertEqual(fetched.first?.toValue().condition, .injured)
    }

    func testVolunteerTaskRoundTrip() {
        let original = SampleData.tasks[0]
        let restored = VolunteerTaskRecord(from: original).toValue()
        XCTAssertEqual(restored, original)
    }

    func testUserProfileRoundTrip() {
        let original = SampleData.profile
        let restored = UserProfileRecord(from: original).toValue()
        XCTAssertEqual(restored, original)
    }
}
