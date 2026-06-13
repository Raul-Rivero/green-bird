import XCTest
@testable import CoastalCore

final class SampleDataTests: XCTestCase {
    func testProfileMatchesSessionUser() {
        XCTAssertEqual(SampleData.profile.id, SampleData.session.userID)
        XCTAssertEqual(SampleData.profile.role, .volunteer)
    }

    func testTasksAreAssignedToSampleUserAndPending() {
        XCTAssertEqual(SampleData.tasks.count, 2)
        for task in SampleData.tasks {
            XCTAssertEqual(task.assignedToUserID, SampleData.profile.id)
            XCTAssertEqual(task.status, .pending)
        }
    }

    func testFirstTaskIsTheNestSurvey() {
        let first = SampleData.tasks[0]
        XCTAssertEqual(first.title, "Survey Lot 4 for new turtle nests")
        XCTAssertEqual(first.kind, .nestSurvey)
    }
}
