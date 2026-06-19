import Foundation
import CoastalCore

/// A ProfileProvider that always throws — simulates being offline.
struct FailingProfileProvider: ProfileProvider {
    struct OfflineError: Error {}
    func profile(for userID: UUID) async throws -> UserProfile { throw OfflineError() }
    func assignedTasks(for userID: UUID) async throws -> [VolunteerTask] { throw OfflineError() }
}

/// A SightingUploader that records calls and can be forced to fail.
final class SpyUploader: SightingUploader, @unchecked Sendable {
    private(set) var uploaded: [Sighting] = []
    var shouldFail = false
    struct Boom: Error {}
    func upload(_ sighting: Sighting) async throws {
        if shouldFail { throw Boom() }
        uploaded.append(sighting)
    }
}
