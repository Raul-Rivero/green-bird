import Foundation

/// Abstracts the network upload of a sighting, so SyncQueue is testable
/// and has no direct backend dependency. Implemented in the app layer.
public protocol SightingUploader: Sendable {
    func upload(_ sighting: Sighting) async throws
}
