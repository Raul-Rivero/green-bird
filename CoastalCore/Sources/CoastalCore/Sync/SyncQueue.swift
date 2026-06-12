import Foundation

/// Offline-first upload queue. Holds sightings until they upload successfully.
public actor SyncQueue {
    private var queued: [Sighting]
    private let uploader: SightingUploader

    public init(uploader: SightingUploader, initial: [Sighting] = []) {
        self.uploader = uploader
        self.queued = initial
    }

    public func enqueue(_ sighting: Sighting) {
        var s = sighting
        s.syncStatus = .pending
        queued.append(s)
    }

    public func pendingCount() -> Int {
        queued.count
    }

    /// Attempts to upload every queued sighting. Returns the attempted
    /// sightings with their resulting status. Synced ones leave the queue;
    /// failed ones stay for the next flush.
    @discardableResult
    public func flush() async -> [Sighting] {
        var attempted: [Sighting] = []
        var stillQueued: [Sighting] = []

        for var sighting in queued {
            do {
                try await uploader.upload(sighting)
                sighting.syncStatus = .synced
            } catch {
                sighting.syncStatus = .failed
                stillQueued.append(sighting)
            }
            attempted.append(sighting)
        }

        queued = stillQueued
        return attempted
    }
}
