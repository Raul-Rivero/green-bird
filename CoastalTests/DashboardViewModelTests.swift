import XCTest
import SwiftData
import CoastalCore
@testable import Coastal

final class DashboardViewModelTests: XCTestCase {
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
    func testOnlineLoadPopulatesAndCaches() async throws {
        let context = try inMemoryContext()
        let model = DashboardViewModel()
        await model.load(
            auth: StubAuthProvider(),
            profile: StubProfileProvider(),
            context: context
        )
        XCTAssertEqual(model.profile?.displayName, "Maria Reyes")
        XCTAssertEqual(model.tasks.count, SampleData.tasks.count)
        // Cached to SwiftData:
        let cached = try context.fetch(FetchDescriptor<VolunteerTaskRecord>())
        XCTAssertEqual(cached.count, SampleData.tasks.count)
    }

    @MainActor
    func testOfflineLoadFallsBackToCache() async throws {
        let context = try inMemoryContext()
        context.insert(UserProfileRecord(from: SampleData.profile))
        for task in SampleData.tasks { context.insert(VolunteerTaskRecord(from: task)) }
        try context.save()

        let model = DashboardViewModel()
        await model.load(
            auth: StubAuthProvider(),
            profile: FailingProfileProvider(),
            context: context
        )
        XCTAssertEqual(model.profile?.displayName, "Maria Reyes")
        XCTAssertEqual(model.tasks.count, SampleData.tasks.count)
        XCTAssertTrue(model.isOffline)
    }

    @MainActor
    func testPendingSyncCountCountsPendingAndFailed() async throws {
        let context = try inMemoryContext()
        context.insert(SightingRecord(from: Sighting(speciesID: "a", condition: .unknown, notes: "", syncStatus: .pending)))
        context.insert(SightingRecord(from: Sighting(speciesID: "b", condition: .unknown, notes: "", syncStatus: .failed)))
        context.insert(SightingRecord(from: Sighting(speciesID: "c", condition: .unknown, notes: "", syncStatus: .synced)))
        try context.save()

        let model = DashboardViewModel()
        await model.load(auth: StubAuthProvider(), profile: StubProfileProvider(), context: context)
        XCTAssertEqual(model.pendingSyncCount, 2)
    }

    @MainActor
    func testGreetingUsesFirstName() async throws {
        let context = try inMemoryContext()
        let model = DashboardViewModel()
        await model.load(auth: StubAuthProvider(), profile: StubProfileProvider(), context: context)
        XCTAssertTrue(model.greeting.contains("Maria"))
    }
}
