import Foundation
import SwiftData
import CoastalCore

/// SwiftData wrapper for `CoastalCore.VolunteerTask` (assigned tasks, cached
/// locally so the dashboard works offline).
@Model
final class VolunteerTaskRecord {
    @Attribute(.unique) var id: UUID
    var title: String
    var detail: String
    var dueDate: Date
    var locationName: String
    var latitude: Double?
    var longitude: Double?
    var kindRaw: String
    var statusRaw: String
    var assignedToUserID: UUID

    init(from task: VolunteerTask) {
        id = task.id
        title = task.title
        detail = task.detail
        dueDate = task.dueDate
        locationName = task.locationName
        latitude = task.latitude
        longitude = task.longitude
        kindRaw = task.kind.rawValue
        statusRaw = task.status.rawValue
        assignedToUserID = task.assignedToUserID
    }

    func toValue() -> VolunteerTask {
        VolunteerTask(
            id: id,
            title: title,
            detail: detail,
            dueDate: dueDate,
            locationName: locationName,
            latitude: latitude,
            longitude: longitude,
            kind: TaskKind(rawValue: kindRaw) ?? .general,
            status: TaskStatus(rawValue: statusRaw) ?? .pending,
            assignedToUserID: assignedToUserID
        )
    }
}
