import Foundation
import SwiftData
import CoastalCore

/// SwiftData wrapper for `CoastalCore.UserProfile` (cached so the app works
/// offline after first sign-in).
@Model
final class UserProfileRecord {
    @Attribute(.unique) var id: UUID
    var displayName: String
    var email: String
    var organizationName: String
    var roleRaw: String

    init(from profile: UserProfile) {
        id = profile.id
        displayName = profile.displayName
        email = profile.email
        organizationName = profile.organizationName
        roleRaw = profile.role.rawValue
    }

    func toValue() -> UserProfile {
        UserProfile(
            id: id,
            displayName: displayName,
            email: email,
            organizationName: organizationName,
            role: VolunteerRole(rawValue: roleRaw) ?? .volunteer
        )
    }
}
