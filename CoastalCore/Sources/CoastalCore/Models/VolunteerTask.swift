import Foundation

/// A task assigned to a volunteer by the non-profit. Assigned outside this app;
/// the iOS client only consumes it. Synced from the backend, cached locally.
public struct VolunteerTask: Codable, Identifiable, Equatable, Sendable {
    public let id: UUID
    public var title: String
    public var detail: String
    public var dueDate: Date
    public var locationName: String
    public var latitude: Double?
    public var longitude: Double?
    public var kind: TaskKind
    public var status: TaskStatus
    public var assignedToUserID: UUID

    public init(
        id: UUID = UUID(),
        title: String,
        detail: String,
        dueDate: Date,
        locationName: String,
        latitude: Double? = nil,
        longitude: Double? = nil,
        kind: TaskKind,
        status: TaskStatus = .pending,
        assignedToUserID: UUID
    ) {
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
}
