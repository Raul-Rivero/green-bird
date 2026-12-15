import XCTest
import SwiftData
import CoastalCore
@testable import Coastal

final class ReportFlowViewModelTests: XCTestCase {
    private let bundle = try! ContentBundle.loadBundled()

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
    func testResolveProtocolUsesSelectorExactMatch() {
        let model = ReportFlowViewModel()
        model.configure(bundle: bundle)
        model.selectedSpeciesID = "loggerhead-sea-turtle"
        model.condition = .nesting
        model.resolveProtocol()
        XCTAssertEqual(model.resolvedProtocol?.id, "loggerhead-nesting")
    }

    @MainActor
    func testResolveProtocolFallsBackToUnknown() {
        let model = ReportFlowViewModel()
        model.configure(bundle: bundle)
        model.selectedSpeciesID = "loggerhead-sea-turtle"
        model.condition = .entangled  // no exact protocol → falls back to unknown
        model.resolveProtocol()
        XCTAssertEqual(model.resolvedProtocol?.id, "loggerhead-unknown")
    }

    @MainActor
    func testSaveWritesRecordAndEnqueues() async throws {
        let context = try inMemoryContext()
        let store = PhotoStore(directory: FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true))

        let model = ReportFlowViewModel()
        model.configure(bundle: bundle)
        model.selectedSpeciesID = "west-indian-manatee"
        model.condition = .injured
        model.notes = "Boat strike near marker 5"
        model.latitude = 25.71
        model.longitude = -80.16
        model.capturedPhotos = [Data([0x01, 0x02])]
        model.resolveProtocol()

        model.save(context: context, photoStore: store, reporterUserID: nil)

        let records = try context.fetch(FetchDescriptor<SightingRecord>())
        XCTAssertEqual(records.count, 1)
        let saved = records[0].toValue()
        XCTAssertEqual(saved.speciesID, "west-indian-manatee")
        XCTAssertEqual(saved.condition, .injured)
        XCTAssertEqual(saved.shownProtocolID, "manatee-injured")
        XCTAssertEqual(saved.photoFilenames.count, 1)
        XCTAssertEqual(saved.syncStatus, .pending)
        XCTAssertTrue(model.didSave)
    }

    @MainActor
    func testSaveIsNoOpWhenSpeciesNotSelected() async throws {
        let context = try inMemoryContext()
        let store = PhotoStore(directory: FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true))

        let model = ReportFlowViewModel()
        model.configure(bundle: bundle)
        // Intentionally leave selectedSpeciesID nil
        model.condition = .injured
        model.notes = "No species set"

        model.save(context: context, photoStore: store, reporterUserID: nil)

        let records = try context.fetch(FetchDescriptor<SightingRecord>())
        XCTAssertEqual(records.count, 0)
        XCTAssertFalse(model.didSave)
    }

    @MainActor
    func testCanIdentifyDrivesStepGating() {
        let model = ReportFlowViewModel()
        XCTAssertFalse(model.canAdvanceFromIdentify)
        model.selectedSpeciesID = "red-lionfish"
        XCTAssertTrue(model.canAdvanceFromIdentify)
    }
}
