import Foundation

/// Deterministic sample data for the stub providers and previews.
/// Replaced by real backend data in Plan 3.
public enum SampleData {
    public static let userID = UUID(uuidString: "11111111-1111-1111-1111-111111111111")!

    public static let session = AuthSession(userID: userID, token: "sample-token")

    public static let profile = UserProfile(
        id: userID,
        displayName: "Maria Reyes",
        email: "maria@example.org",
        organizationName: "South Florida Coastal Watch",
        role: .volunteer
    )

    public static let tasks: [VolunteerTask] = [
        VolunteerTask(
            id: UUID(uuidString: "22222222-2222-2222-2222-222222222222")!,
            title: "Survey Lot 4 for new turtle nests",
            detail: "Walk the dune line and flag fresh crawls.",
            dueDate: Date(timeIntervalSince1970: 1_781_337_600),
            locationName: "Crandon Beach",
            latitude: 25.71,
            longitude: -80.16,
            kind: .nestSurvey,
            status: .pending,
            assignedToUserID: userID
        ),
        VolunteerTask(
            id: UUID(uuidString: "33333333-3333-3333-3333-333333333333")!,
            title: "Weekly reef-health photo log",
            detail: "Photograph the marked reef transect.",
            dueDate: Date(timeIntervalSince1970: 1_781_337_600),
            locationName: "Biscayne National Park",
            kind: .photoLog,
            status: .pending,
            assignedToUserID: userID
        )
    ]
}
