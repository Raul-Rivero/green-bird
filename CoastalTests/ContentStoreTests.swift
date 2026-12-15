import XCTest
import CoastalCore
@testable import Coastal

private struct FailingContentProvider: ContentProvider {
    func currentVersion() async throws -> Int { throw URLError(.notConnectedToInternet) }
    func fetchContent() async throws -> ContentBundle { throw URLError(.notConnectedToInternet) }
}

private struct FixedContentProvider: ContentProvider {
    let version: Int
    let bundle: ContentBundle
    func currentVersion() async throws -> Int { version }
    func fetchContent() async throws -> ContentBundle { bundle }
}

final class ContentStoreTests: XCTestCase {
    @MainActor
    func testFallsBackToBundledWhenProviderFails() async throws {
        let store = ContentStore(cacheURL: Self.tempCache())
        let bundle = await store.resolvedBundle(using: FailingContentProvider())
        let bundled = try ContentBundle.loadBundled()
        XCTAssertEqual(bundle.species.count, bundled.species.count)
    }

    @MainActor
    func testFetchesAndCachesWhenVersionNewer() async throws {
        let url = Self.tempCache()
        let one = Species(id: "x", commonName: "X", scientificName: "Xx", category: .other,
                          protectedStatus: .common, traits: [], referencePhotoNames: [], protocolIDs: [])
        let provider = FixedContentProvider(version: 99, bundle: ContentBundle(species: [one], protocols: []))
        let store = ContentStore(cacheURL: url)
        let bundle = await store.resolvedBundle(using: provider)
        XCTAssertEqual(bundle.species.map(\.id), ["x"])
        // second store reading the same cache, provider now failing → serves cache (version 99)
        let store2 = ContentStore(cacheURL: url)
        let cached = await store2.resolvedBundle(using: FailingContentProvider())
        XCTAssertEqual(cached.species.map(\.id), ["x"])
    }

    @MainActor
    func testDemoModeNeverServesContentSavedByAnOlderBuild() async throws {
        let url = Self.tempCache()
        let old = Species(id: "old", commonName: "Old", scientificName: "O", category: .other,
                          protectedStatus: .common, traits: [], referencePhotoNames: [], protocolIDs: [])
        // Version 0 is the bundled content, so nothing saved under it may outlive an update.
        _ = await ContentStore(cacheURL: url).resolvedBundle(
            using: FixedContentProvider(version: 0, bundle: ContentBundle(species: [old], protocols: [])))
        let updated = ContentStore(cacheURL: url)
        let bundled = try ContentBundle.loadBundled()
        XCTAssertEqual(updated.localBundle(), bundled)
        let resolved = await updated.resolvedBundle(using: BundledContentProvider())
        XCTAssertEqual(resolved, bundled)
    }

    private static func tempCache() -> URL {
        FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID()).json")
    }
}
