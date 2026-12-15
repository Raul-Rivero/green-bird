import Foundation
import SwiftData
import CoastalCore

extension Notification.Name {
    /// Posted after reports were uploaded or failed, so screens can refresh.
    static let sightingsDidSync = Notification.Name("sightingsDidSync")
}

/// Bridges the durable SwiftData store and the in-memory `SyncQueue`: flushes
/// the volunteer's pending/failed `SightingRecord`s through the uploader and
/// writes the resulting status back.
@MainActor
enum SyncCoordinator {
    private struct Request {
        let context: ModelContext
        let uploader: any SightingUploader
        let userID: UUID?
    }

    private static var isRunning = false
    private static var queued: Request?

    /// Returns the number of records that synced. Launch, reconnecting, saving and
    /// "Sync now" can overlap: a call made during a sync runs right after it.
    @discardableResult
    static func syncPending(context: ModelContext, uploader: any SightingUploader, userID: UUID?) async -> Int {
        let request = Request(context: context, uploader: uploader, userID: userID)
        guard !isRunning else {
            queued = request
            return 0
        }
        isRunning = true
        defer { isRunning = false }

        var synced = 0
        var next: Request? = request
        while let current = next {
            queued = nil
            synced += await flush(current)
            next = queued
        }
        return synced
    }

    private static func flush(_ request: Request) async -> Int {
        let records = SightingRecord.unsynced(in: request.context, userID: request.userID)
        guard !records.isEmpty else { return 0 }

        let queue = SyncQueue(uploader: request.uploader, initial: records.map { $0.toValue() })
        let results = await queue.flush()

        var syncedCount = 0
        let byID = Dictionary(uniqueKeysWithValues: results.map { ($0.id, $0.syncStatus) })
        for record in records {
            if let status = byID[record.id] {
                record.syncStatusRaw = status.rawValue
                if status == .synced { syncedCount += 1 }
            }
        }
        // If this fails the reports stay unsynced on disk and upload again; uploads are idempotent.
        try? request.context.save()
        NotificationCenter.default.post(name: .sightingsDidSync, object: nil)
        return syncedCount
    }
}
