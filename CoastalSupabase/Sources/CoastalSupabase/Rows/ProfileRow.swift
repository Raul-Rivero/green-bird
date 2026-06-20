import Foundation
import CoastalCore

struct ProfileRow: Codable {
    let id: UUID
    let displayName: String
    let email: String
    let organizationName: String
    let role: String
    let isAdmin: Bool

    enum CodingKeys: String, CodingKey {
        case id
        case displayName = "display_name"
        case email
        case organizationName = "organization_name"
        case role
        case isAdmin = "is_admin"
    }

    init(id: UUID, displayName: String, email: String, organizationName: String, role: String, isAdmin: Bool) {
        self.id = id
        self.displayName = displayName
        self.email = email
        self.organizationName = organizationName
        self.role = role
        self.isAdmin = isAdmin
    }

    func toValue() throws -> UserProfile {
        guard let r = VolunteerRole(rawValue: role) else {
            throw RowError.badEnum("role", role)
        }
        return UserProfile(
            id: id,
            displayName: displayName,
            email: email,
            organizationName: organizationName,
            role: r
        )
    }
}
