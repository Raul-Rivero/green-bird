import Foundation
import CoastalCore

struct SpeciesRow: Codable {
    let id: String
    let commonName: String
    let scientificName: String
    let category: String
    let protectedStatus: String
    let traits: [String]
    let referencePhotoNames: [String]
    let protocolIDs: [String]

    enum CodingKeys: String, CodingKey {
        case id
        case commonName = "common_name"
        case scientificName = "scientific_name"
        case category
        case protectedStatus = "protected_status"
        case traits
        case referencePhotoNames = "reference_photo_names"
        case protocolIDs = "protocol_ids"
    }

    init(from s: Species) {
        id = s.id
        commonName = s.commonName
        scientificName = s.scientificName
        category = s.category.rawValue
        protectedStatus = s.protectedStatus.rawValue
        traits = s.traits
        referencePhotoNames = s.referencePhotoNames
        protocolIDs = s.protocolIDs
    }

    func toValue() throws -> Species {
        guard let cat = SpeciesCategory(rawValue: category) else {
            throw RowError.badEnum("category", category)
        }
        guard let status = ProtectedStatus(rawValue: protectedStatus) else {
            throw RowError.badEnum("protected_status", protectedStatus)
        }
        return Species(
            id: id,
            commonName: commonName,
            scientificName: scientificName,
            category: cat,
            protectedStatus: status,
            traits: traits,
            referencePhotoNames: referencePhotoNames,
            protocolIDs: protocolIDs
        )
    }
}
