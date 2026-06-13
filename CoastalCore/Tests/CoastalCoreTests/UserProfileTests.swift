import XCTest
@testable import CoastalCore

final class UserProfileTests: XCTestCase {
    func testCodableRoundTrip() throws {
        let profile = UserProfile(
            id: UUID(uuidString: "11111111-1111-1111-1111-111111111111")!,
            displayName: "Maria Reyes",
            email: "maria@example.org",
            organizationName: "South Florida Coastal Watch",
            role: .volunteer
        )
        let data = try JSONEncoder().encode(profile)
        let decoded = try JSONDecoder().decode(UserProfile.self, from: data)
        XCTAssertEqual(decoded, profile)
    }

    func testIdentifiableUsesID() {
        let id = UUID()
        let profile = UserProfile(id: id, displayName: "X", email: "x@y.z",
                                  organizationName: "Org", role: .volunteer)
        XCTAssertEqual(profile.id, id)
    }
}
