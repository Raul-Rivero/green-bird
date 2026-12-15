import Foundation

/// A volunteer's field report. Created offline; synced when online.
public struct Sighting: Codable, Identifiable, Equatable, Hashable, Sendable {
    public let id: UUID
    public var speciesID: String?
    public var condition: Condition
    public var notes: String
    public var latitude: Double?
    public var longitude: Double?
    public var timestamp: Date
    /// Filenames of photos stored in the app's local container.
    public var photoFilenames: [String]
    /// The protocol that was shown to the volunteer, for audit.
    public var shownProtocolID: String?
    public var syncStatus: SyncStatus
    /// The volunteer who made the report; only they may upload it.
    public var reporterUserID: UUID?

    public init(
        id: UUID = UUID(),
        speciesID: String?,
        condition: Condition,
        notes: String,
        latitude: Double? = nil,
        longitude: Double? = nil,
        timestamp: Date = Date(),
        photoFilenames: [String] = [],
        shownProtocolID: String? = nil,
        syncStatus: SyncStatus = .pending,
        reporterUserID: UUID? = nil
    ) {
        self.id = id
        self.speciesID = speciesID
        self.condition = condition
        self.notes = notes
        self.latitude = latitude
        self.longitude = longitude
        self.timestamp = timestamp
        self.photoFilenames = photoFilenames
        self.shownProtocolID = shownProtocolID
        self.syncStatus = syncStatus
        self.reporterUserID = reporterUserID
    }
}
