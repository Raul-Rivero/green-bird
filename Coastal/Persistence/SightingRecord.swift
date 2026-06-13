import Foundation
import SwiftData
import CoastalCore

/// SwiftData persistence wrapper for the canonical `CoastalCore.Sighting`.
/// Enums are stored as their raw-value strings; `init(from:)` / `toValue()`
/// keep the value type authoritative.
@Model
final class SightingRecord {
    @Attribute(.unique) var id: UUID
    var speciesID: String?
    var conditionRaw: String
    var notes: String
    var latitude: Double?
    var longitude: Double?
    var timestamp: Date
    var photoFilenames: [String]
    var shownProtocolID: String?
    var syncStatusRaw: String

    init(from sighting: Sighting) {
        id = sighting.id
        speciesID = sighting.speciesID
        conditionRaw = sighting.condition.rawValue
        notes = sighting.notes
        latitude = sighting.latitude
        longitude = sighting.longitude
        timestamp = sighting.timestamp
        photoFilenames = sighting.photoFilenames
        shownProtocolID = sighting.shownProtocolID
        syncStatusRaw = sighting.syncStatus.rawValue
    }

    func toValue() -> Sighting {
        Sighting(
            id: id,
            speciesID: speciesID,
            condition: Condition(rawValue: conditionRaw) ?? .unknown,
            notes: notes,
            latitude: latitude,
            longitude: longitude,
            timestamp: timestamp,
            photoFilenames: photoFilenames,
            shownProtocolID: shownProtocolID,
            syncStatus: SyncStatus(rawValue: syncStatusRaw) ?? .pending
        )
    }
}
