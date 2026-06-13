import XCTest
@testable import CoastalCore

final class EnumsTests: XCTestCase {
    func testVolunteerRoleRawValue() {
        XCTAssertEqual(VolunteerRole.volunteer.rawValue, "volunteer")
    }

    func testTaskKindCases() {
        XCTAssertEqual(Set(TaskKind.allCases), [.nestSurvey, .photoLog, .general])
    }

    func testTaskStatusRoundTrips() throws {
        let data = try JSONEncoder().encode(TaskStatus.done)
        let decoded = try JSONDecoder().decode(TaskStatus.self, from: data)
        XCTAssertEqual(decoded, .done)
    }
}
