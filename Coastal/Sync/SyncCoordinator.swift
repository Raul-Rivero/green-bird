import Foundation
import SwiftData
import CoastalCore

/// Bridges the durable SwiftData store and the in-memory `SyncQueue`: flushes
/// every pending/failed `SightingRecord` through the uploader and writes the
/// resulting status back. Returns the number of records that synced.
enum SyncCoordinator {
    @MainActor @discardableResult
    static func syncPending(context: ModelContext, uploader: any SightingUploader) async -> Int {
        let pending = SyncStatus.pending.rawValue
        let failed = SyncStatus.failed.rawValue
        let descriptor = FetchDescriptor<SightingRecord>(
            predicate: #Predicate { $0.syncStatusRaw == pending || $0.syncStatusRaw == failed }
        )
        let records = (try? context.fetch(descriptor)) ?? []
        guard !records.isEmpty else { return 0 }

        let queue = SyncQueue(uploader: uploader, initial: records.map { $0.toValue() })
        let results = await queue.flush()

        var syncedCount = 0
        let byID = Dictionary(uniqueKeysWithValues: results.map { ($0.id, $0.syncStatus) })
        for record in records {
            if let status = byID[record.id] {
                record.syncStatusRaw = status.rawValue
                if status == .synced { syncedCount += 1 }
            }
        }
        try? context.save()
        return syncedCount
    }
}
