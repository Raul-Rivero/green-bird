import Foundation

/// A volunteer's account record. Synced from the backend, cached locally.
public struct UserProfile: Codable, Identifiable, Equatable, Sendable {
    public let id: UUID
    public var displayName: String
    public var email: String
    /// The non-profit the volunteer reports to.
    public var organizationName: String
    public var role: VolunteerRole

    public init(
        id: UUID = UUID(),
        displayName: String,
        email: String,
        organizationName: String,
        role: VolunteerRole = .volunteer
    ) {
        self.id = id
        self.displayName = displayName
        self.email = email
        self.organizationName = organizationName
        self.role = role
    }
}
