import XCTest
@testable import CoastalCore

final class StubProviderTests: XCTestCase {
    func testStubAuthReturnsSampleSession() async {
        let auth = StubAuthProvider()
        let session = await auth.currentSession()
        XCTAssertEqual(session, SampleData.session)
    }

    func testStubAuthSignInReturnsSession() async throws {
        let auth = StubAuthProvider()
        let session = try await auth.signIn(email: "a@b.c", password: "pw")
        XCTAssertEqual(session.userID, SampleData.userID)
    }

    func testStubProfileReturnsSampleProfile() async throws {
        let provider = StubProfileProvider()
        let profile = try await provider.profile(for: SampleData.userID)
        XCTAssertEqual(profile, SampleData.profile)
    }

    func testStubProfileIgnoresUserID() async throws {
        let profile = try await StubProfileProvider().profile(for: UUID())
        XCTAssertEqual(profile.id, SampleData.userID)
    }

    func testStubProfileReturnsAssignedTasks() async throws {
        let provider = StubProfileProvider()
        let tasks = try await provider.assignedTasks(for: SampleData.userID)
        XCTAssertEqual(tasks, SampleData.tasks)
    }
}
