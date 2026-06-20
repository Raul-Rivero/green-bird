import Foundation
import CoastalCore

struct SightingRow: Codable {
    let id: UUID
    let reporterUserID: UUID
    let speciesID: String?
    let condition: String
    let notes: String
    let latitude: Double?
    let longitude: Double?
    let timestamp: Date
    let photoPaths: [String]
    let shownProtocolID: String?

    enum CodingKeys: String, CodingKey {
        case id
        case reporterUserID = "reporter_user_id"
        case speciesID = "species_id"
        case condition, notes, latitude, longitude, timestamp
        case photoPaths = "photo_paths"
        case shownProtocolID = "shown_protocol_id"
    }

    init(from s: Sighting, reporterUserID: UUID, photoPaths: [String]) {
        id = s.id
        self.reporterUserID = reporterUserID
        speciesID = s.speciesID
        condition = s.condition.rawValue
        notes = s.notes
        latitude = s.latitude
        longitude = s.longitude
        timestamp = s.timestamp
        self.photoPaths = photoPaths
        shownProtocolID = s.shownProtocolID
    }
}
