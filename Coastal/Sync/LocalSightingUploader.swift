import Foundation
import CoastalCore

/// Used when no backend is configured. Always fails, so reports stay on the
/// device as unsent instead of being marked synced when nothing received them.
struct LocalSightingUploader: SightingUploader {
    struct NoBackend: Error {}

    func upload(_ sighting: Sighting) async throws {
        throw NoBackend()
    }
}
