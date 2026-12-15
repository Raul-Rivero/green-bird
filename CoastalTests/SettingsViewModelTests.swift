import XCTest
import SwiftData
import CoastalCore
@testable import Coastal

final class SettingsViewModelTests: XCTestCase {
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
    func testLoadReadsCachedProfile() throws {
        let context = try inMemoryContext()
        context.insert(UserProfileRecord(from: SampleData.profile))
        try context.save()

        let model = SettingsViewModel()
        model.load(context: context, userID: SampleData.profile.id)
        XCTAssertEqual(model.profile?.email, "maria@example.org")
    }
}
