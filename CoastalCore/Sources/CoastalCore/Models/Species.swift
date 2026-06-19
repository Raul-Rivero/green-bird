import Foundation

/// A South Florida coastal species the app can recognize and advise on.
/// Bundled, read-only reference data.
public struct Species: Codable, Identifiable, Equatable, Hashable, Sendable {
    public let id: String
    public let commonName: String
    public let scientificName: String
    public let category: SpeciesCategory
    public let protectedStatus: ProtectedStatus
    /// Short visual cues used for filtering in the field guide.
    public let traits: [String]
    /// Names of bundled reference images (resolved by the app layer).
    public let referencePhotoNames: [String]
    /// IDs of the protocols that apply to this species.
    public let protocolIDs: [String]

    public init(
        id: String,
        commonName: String,
        scientificName: String,
        category: SpeciesCategory,
        protectedStatus: ProtectedStatus,
        traits: [String],
        referencePhotoNames: [String],
        protocolIDs: [String]
    ) {
        self.id = id
        self.commonName = commonName
        self.scientificName = scientificName
        self.category = category
        self.protectedStatus = protectedStatus
        self.traits = traits
        self.referencePhotoNames = referencePhotoNames
        self.protocolIDs = protocolIDs
    }
}
