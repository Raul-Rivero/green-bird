import Foundation
import CoastalCore

struct ProtocolRow: Codable {
    let id: String
    let speciesID: String
    let condition: String
    let urgency: String
    let dos: [String]
    let donts: [String]
    let contactName: String
    let contactPhone: String

    enum CodingKeys: String, CodingKey {
        case id
        case speciesID = "species_id"
        case condition, urgency, dos, donts
        case contactName = "contact_name"
        case contactPhone = "contact_phone"
    }

    init(from p: ResponseProtocol) {
        id = p.id
        speciesID = p.speciesID
        condition = p.condition.rawValue
        urgency = p.urgency.rawValue
        dos = p.dos
        donts = p.donts
        contactName = p.contactName
        contactPhone = p.contactPhone
    }

    func toValue() throws -> ResponseProtocol {
        guard let cond = Condition(rawValue: condition) else {
            throw RowError.badEnum("condition", condition)
        }
        guard let urg = UrgencyLevel(rawValue: urgency) else {
            throw RowError.badEnum("urgency", urgency)
        }
        return ResponseProtocol(
            id: id,
            speciesID: speciesID,
            condition: cond,
            urgency: urg,
            dos: dos,
            donts: donts,
            contactName: contactName,
            contactPhone: contactPhone
        )
    }
}
