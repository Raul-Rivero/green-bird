import XCTest
import SwiftUI
import SwiftData
import CoastalCore
@testable import Coastal

/// The problems that would hurt volunteers on a beach: shared phones, weak
/// signal, failed saves and animals that aren't in the guide.
final class FieldReliabilityTests: XCTestCase {
    private let ana = UUID()
    private let ben = UUID()

    @MainActor
    private func inMemoryContext() throws -> ModelContext {
        ModelContext(try ModelContainer(
            for: SightingRecord.self, VolunteerTaskRecord.self, UserProfileRecord.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)))
    }

    private func report(by user: UUID?, notes: String = "") -> SightingRecord {
        SightingRecord(from: Sighting(speciesID: "a", condition: .unknown, notes: notes,
                                      reporterUserID: user))
    }

    private func tempStore() -> PhotoStore {
        PhotoStore(directory: FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString))
    }

    // MARK: Shared phones

    @MainActor
    func testSyncOnlyUploadsTheSignedInVolunteersReports() async throws {
        let context = try inMemoryContext()
        context.insert(report(by: ana, notes: "ana"))
        context.insert(report(by: ben, notes: "ben"))
        let uploader = SpyUploader()
        await SyncCoordinator.syncPending(context: context, uploader: uploader, userID: ben)
        XCTAssertEqual(uploader.uploaded.map(\.notes), ["ben"])
    }

    @MainActor
    func testLogShowsOnlyTheSignedInVolunteersReports() throws {
        let context = try inMemoryContext()
        context.insert(report(by: ana, notes: "ana"))
        context.insert(report(by: ben, notes: "ben"))
        let model = SightingsViewModel()
        model.load(context: context, userID: ana)
        XCTAssertEqual(model.sightings.map(\.notes), ["ana"])
    }

    @MainActor
    func testSettingsIgnoresAnotherVolunteersProfileAndReports() throws {
        let context = try inMemoryContext()
        context.insert(UserProfileRecord(from: SampleData.profile))
        context.insert(report(by: ana))
        let model = SettingsViewModel()
        model.load(context: context, userID: ben)
        XCTAssertNil(model.profile)
        XCTAssertEqual(model.pendingCount, 0)
    }

    @MainActor
    func testHomeIgnoresAnotherVolunteersCachedProfile() async throws {
        let context = try inMemoryContext()
        context.insert(UserProfileRecord(from: SampleData.profile))
        for task in SampleData.tasks { context.insert(VolunteerTaskRecord(from: task)) }
        let model = DashboardViewModel()
        await model.load(auth: FixedAuth(userID: ben), profile: FailingProfileProvider(), context: context)
        XCTAssertNil(model.profile)
        XCTAssertTrue(model.tasks.isEmpty)
    }

    @MainActor
    func testSaveRecordsWhoMadeTheReport() throws {
        let context = try inMemoryContext()
        let model = ReportFlowViewModel()
        model.selectedSpeciesID = "a"
        model.save(context: context, photoStore: tempStore(), reporterUserID: ana)
        XCTAssertEqual(try context.fetch(FetchDescriptor<SightingRecord>()).first?.reporterUserID, ana)
    }

    // MARK: Sync

    @MainActor
    func testReportSavedDuringASyncIsAlsoUploaded() async throws {
        let context = try inMemoryContext()
        context.insert(report(by: ana, notes: "first"))
        let late = report(by: ana, notes: "second")
        let uploader = HookUploader()
        uploader.onFirstUpload = { @MainActor in
            context.insert(late)
            // Overlaps the running sync: must neither double-upload nor be dropped.
            await SyncCoordinator.syncPending(context: context, uploader: uploader, userID: self.ana)
        }
        await SyncCoordinator.syncPending(context: context, uploader: uploader, userID: ana)
        XCTAssertEqual(uploader.notes, ["first", "second"])
    }

    @MainActor
    func testReportsAreNeverMarkedSyncedWithoutABackend() async throws {
        let context = try inMemoryContext()
        context.insert(report(by: ana))
        let synced = await SyncCoordinator.syncPending(
            context: context, uploader: LocalSightingUploader(), userID: ana)
        XCTAssertEqual(synced, 0)
    }

    // MARK: Saving

    @MainActor
    func testFailedPhotoSaveIsReportedAndKeepsTheReportOpen() throws {
        let context = try inMemoryContext()
        // A plain file where the folder should be makes every photo write fail.
        let blocked = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try Data().write(to: blocked)
        let model = ReportFlowViewModel()
        model.selectedSpeciesID = "a"
        model.capturedPhotos = [Data([1])]
        model.save(context: context, photoStore: PhotoStore(directory: blocked), reporterUserID: ana)
        XCTAssertFalse(model.didSave)
        XCTAssertNotNil(model.saveError)
        XCTAssertEqual(model.capturedPhotos.count, 1)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<SightingRecord>()), 0)
    }

    @MainActor
    func testLibraryPhotosAreConvertedToJPEG() throws {
        let png = UIGraphicsImageRenderer(size: CGSize(width: 4, height: 4)).pngData { _ in }
        let model = ReportFlowViewModel()
        model.addPhoto(png)
        XCTAssertEqual(try XCTUnwrap(model.capturedPhotos.first).prefix(2), Data([0xFF, 0xD8]))
    }

    // MARK: Animals that aren't in the guide

    @MainActor
    func testUnidentifiedAnimalCanBeReported() throws {
        let context = try inMemoryContext()
        let model = ReportFlowViewModel()
        model.selectedSpeciesID = "a"
        model.selectUnidentified()
        XCTAssertNil(model.selectedSpeciesID)
        XCTAssertTrue(model.canAdvanceFromIdentify)
        model.save(context: context, photoStore: tempStore(), reporterUserID: ana)
        XCTAssertTrue(model.didSave)
        XCTAssertNil(try XCTUnwrap(context.fetch(FetchDescriptor<SightingRecord>()).first).speciesID)
    }

    @MainActor
    func testPickingASpeciesClearsUnidentified() {
        let model = ReportFlowViewModel()
        model.selectUnidentified()
        model.selectedSpeciesID = "a"
        XCTAssertFalse(model.isUnidentified)
    }

    // MARK: Weak signal

    @MainActor
    func testGuideIsAvailableWithoutTheNetwork() {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID()).json")
        XCTAssertFalse(ContentStore(cacheURL: url).localBundle().species.isEmpty)
    }

    @MainActor
    func testHomeShowsSavedDataWhileTheNetworkIsStillLoading() async throws {
        let context = try inMemoryContext()
        context.insert(UserProfileRecord(from: SampleData.profile))
        let model = DashboardViewModel()
        var nameDuringFetch: String?
        let provider = ProbeProfileProvider { @MainActor in nameDuringFetch = model.profile?.displayName }
        await model.load(auth: StubAuthProvider(), profile: provider, context: context)
        XCTAssertEqual(nameDuringFetch, SampleData.profile.displayName)
    }

    // MARK: Dark mode

    func testTextContrastsWithTheBackgroundInBothModes() {
        for style in [UIUserInterfaceStyle.light, .dark] {
            let traits = UITraitCollection(userInterfaceStyle: style)
            let background = luminance(UIColor(Theme.sand), traits)
            XCTAssertGreaterThan(contrast(luminance(.label, traits), background), 7, "text, \(style.rawValue)")
            XCTAssertGreaterThan(contrast(luminance(UIColor(Theme.oceanTeal), traits), background), 4,
                                 "teal, \(style.rawValue)")
        }
    }

    private func contrast(_ a: Double, _ b: Double) -> Double { (max(a, b) + 0.05) / (min(a, b) + 0.05) }

    private func luminance(_ color: UIColor, _ traits: UITraitCollection) -> Double {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        color.resolvedColor(with: traits).getRed(&r, green: &g, blue: &b, alpha: &a)
        func linear(_ c: CGFloat) -> Double { c <= 0.03928 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4) }
        return 0.2126 * linear(r) + 0.7152 * linear(g) + 0.0722 * linear(b)
    }
}

private struct FixedAuth: AuthProvider {
    let userID: UUID
    func currentSession() async -> AuthSession? { AuthSession(userID: userID, token: "t") }
    func signIn(email: String, password: String) async throws -> AuthSession { AuthSession(userID: userID, token: "t") }
    func signOut() async {}
}

private struct ProbeProfileProvider: ProfileProvider {
    let onFetch: @Sendable () async -> Void
    func profile(for userID: UUID) async throws -> UserProfile { await onFetch(); return SampleData.profile }
    func assignedTasks(for userID: UUID) async throws -> [VolunteerTask] { [] }
}

private final class HookUploader: SightingUploader, @unchecked Sendable {
    var onFirstUpload: (@Sendable () async -> Void)?
    private(set) var notes: [String] = []
    func upload(_ sighting: Sighting) async throws {
        notes.append(sighting.notes)
        let hook = onFirstUpload
        onFirstUpload = nil
        await hook?()
    }
}
