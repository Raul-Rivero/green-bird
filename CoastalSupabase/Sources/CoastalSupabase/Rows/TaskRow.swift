import Foundation
import CoastalCore

struct TaskRow: Codable {
    let id: UUID
    let title: String
    let detail: String
    let dueDate: Date
    let locationName: String
    let latitude: Double?
    let longitude: Double?
    let kind: String
    let status: String
    let assignedToUserID: UUID

    enum CodingKeys: String, CodingKey {
        case id, title, detail
        case dueDate = "due_date"
        case locationName = "location_name"
        case latitude, longitude, kind, status
        case assignedToUserID = "assigned_to_user_id"
    }

    init(id: UUID, title: String, detail: String, dueDate: Date, locationName: String,
         latitude: Double?, longitude: Double?, kind: String, status: String, assignedToUserID: UUID) {
        self.id = id
        self.title = title
        self.detail = detail
        self.dueDate = dueDate
        self.locationName = locationName
        self.latitude = latitude
        self.longitude = longitude
        self.kind = kind
        self.status = status
        self.assignedToUserID = assignedToUserID
    }

    func toValue() throws -> VolunteerTask {
        guard let k = TaskKind(rawValue: kind) else {
            throw RowError.badEnum("kind", kind)
        }
        guard let st = TaskStatus(rawValue: status) else {
            throw RowError.badEnum("status", status)
        }
        return VolunteerTask(
            id: id,
            title: title,
            detail: detail,
            dueDate: dueDate,
            locationName: locationName,
            latitude: latitude,
            longitude: longitude,
            kind: k,
            status: st,
            assignedToUserID: assignedToUserID
        )
    }
}
