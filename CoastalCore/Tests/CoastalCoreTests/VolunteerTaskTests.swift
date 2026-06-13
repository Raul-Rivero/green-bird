import XCTest
@testable import CoastalCore

final class VolunteerTaskTests: XCTestCase {
    func testCodableRoundTrip() throws {
        let task = VolunteerTask(
            id: UUID(uuidString: "22222222-2222-2222-2222-222222222222")!,
            title: "Survey Lot 4 for new turtle nests",
            detail: "Walk the dune line and flag fresh crawls.",
            dueDate: Date(timeIntervalSince1970: 1_781_337_600),
            locationName: "Crandon Beach",
            latitude: 25.71,
            longitude: -80.16,
            kind: .nestSurvey,
            status: .pending,
            assignedToUserID: UUID(uuidString: "11111111-1111-1111-1111-111111111111")!
        )
        let data = try JSONEncoder().encode(task)
        let decoded = try JSONDecoder().decode(VolunteerTask.self, from: data)
        XCTAssertEqual(decoded, task)
    }

    func testLocationCoordinatesAreOptional() {
        let task = VolunteerTask(
            title: "Weekly reef-health photo log",
            detail: "Photograph the marked reef transect.",
            dueDate: Date(timeIntervalSince1970: 1_781_337_600),
            locationName: "Biscayne",
            kind: .photoLog,
            status: .pending,
            assignedToUserID: UUID()
        )
        XCTAssertNil(task.latitude)
        XCTAssertNil(task.longitude)
    }
}
