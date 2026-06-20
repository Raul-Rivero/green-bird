import XCTest
import CoastalCore
@testable import Coastal

private struct OKAuth: AuthProvider {
    func currentSession() async -> AuthSession? { nil }
    func signIn(email: String, password: String) async throws -> AuthSession {
        AuthSession(userID: UUID(), token: "t")
    }
    func signOut() async {}
}
private struct FailAuth: AuthProvider {
    struct Bad: Error {}
    func currentSession() async -> AuthSession? { nil }
    func signIn(email: String, password: String) async throws -> AuthSession { throw Bad() }
    func signOut() async {}
}

final class SignInViewModelTests: XCTestCase {
    @MainActor func testSuccessReturnsSession() async {
        let vm = SignInViewModel(); vm.email = "m@x.org"; vm.password = "pw"
        let session = await vm.signIn(using: OKAuth())
        XCTAssertNotNil(session)
        XCTAssertNil(vm.errorMessage)
        XCTAssertFalse(vm.isSubmitting)
    }
    @MainActor func testFailureSetsErrorMessage() async {
        let vm = SignInViewModel(); vm.email = "m@x.org"; vm.password = "bad"
        let session = await vm.signIn(using: FailAuth())
        XCTAssertNil(session)
        XCTAssertNotNil(vm.errorMessage)
        XCTAssertFalse(vm.isSubmitting)
    }
}
