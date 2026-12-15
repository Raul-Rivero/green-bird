import Foundation

/// Safety-critical guidance, summarized from official sources, for a species + condition.
/// Never AI-generated. Bundled, read-only.
public struct ResponseProtocol: Codable, Identifiable, Equatable, Sendable {
    public let id: String
    public let speciesID: String
    public let condition: Condition
    public let urgency: UrgencyLevel
    public let dos: [String]
    public let donts: [String]
    public let contactName: String
    public let contactPhone: String

    public init(
        id: String,
        speciesID: String,
        condition: Condition,
        urgency: UrgencyLevel,
        dos: [String],
        donts: [String],
        contactName: String,
        contactPhone: String
    ) {
        self.id = id
        self.speciesID = speciesID
        self.condition = condition
        self.urgency = urgency
        self.dos = dos
        self.donts = donts
        self.contactName = contactName
        self.contactPhone = contactPhone
    }
}
