import Foundation

/// Profile + assigned-tasks seam. Implemented by a stub now, Supabase in Plan 3.
public protocol ProfileProvider: Sendable {
    func profile(for userID: UUID) async throws -> UserProfile
    func assignedTasks(for userID: UUID) async throws -> [VolunteerTask]
}
