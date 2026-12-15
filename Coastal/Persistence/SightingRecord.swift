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
    var reporterUserID: UUID?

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
        reporterUserID = sighting.reporterUserID
    }

    /// Whether the report belongs to `userID`. Reports with no owner predate
    /// ownership tracking and belong to whoever is signed in.
    func belongs(to userID: UUID?) -> Bool {
        reporterUserID == nil || reporterUserID == userID
    }

    /// The volunteer's reports that still have to upload.
    static func unsynced(in context: ModelContext, userID: UUID?) -> [SightingRecord] {
        let pending = SyncStatus.pending.rawValue
        let failed = SyncStatus.failed.rawValue
        let descriptor = FetchDescriptor<SightingRecord>(
            predicate: #Predicate { $0.syncStatusRaw == pending || $0.syncStatusRaw == failed }
        )
        return ((try? context.fetch(descriptor)) ?? []).filter { $0.belongs(to: userID) }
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
            syncStatus: SyncStatus(rawValue: syncStatusRaw) ?? .pending,
            reporterUserID: reporterUserID
        )
    }
}
