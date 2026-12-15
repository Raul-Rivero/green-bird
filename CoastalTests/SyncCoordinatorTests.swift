import XCTest
import SwiftData
import CoastalCore
@testable import Coastal

final class SyncCoordinatorTests: XCTestCase {
    @MainActor
    private func inMemoryContext() throws -> ModelContext {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(
            for: SightingRecord.self, VolunteerTaskRecord.self, UserProfileRecord.self,
            configurations: config
        )
        return ModelContext(container)
    }

    @MainActor
    func testSyncMarksPendingAsSyncedOnSuccess() async throws {
        let context = try inMemoryContext()
        context.insert(SightingRecord(from: Sighting(speciesID: "a", condition: .unknown, notes: "", syncStatus: .pending)))
        try context.save()

        let uploader = SpyUploader()
        let count = await SyncCoordinator.syncPending(context: context, uploader: uploader, userID: nil)

        XCTAssertEqual(count, 1)
        XCTAssertEqual(uploader.uploaded.count, 1)
        let records = try context.fetch(FetchDescriptor<SightingRecord>())
        XCTAssertEqual(records.first?.syncStatusRaw, SyncStatus.synced.rawValue)
    }

    @MainActor
    func testSyncMarksFailedOnUploadError() async throws {
        let context = try inMemoryContext()
        context.insert(SightingRecord(from: Sighting(speciesID: "a", condition: .unknown, notes: "", syncStatus: .pending)))
        try context.save()

        let uploader = SpyUploader()
        uploader.shouldFail = true
        _ = await SyncCoordinator.syncPending(context: context, uploader: uploader, userID: nil)

        let records = try context.fetch(FetchDescriptor<SightingRecord>())
        XCTAssertEqual(records.first?.syncStatusRaw, SyncStatus.failed.rawValue)
    }
}
