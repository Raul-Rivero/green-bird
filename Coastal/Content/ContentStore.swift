import Foundation
import CoastalCore

/// Resolves the encyclopedia ContentBundle: serves a fresh server fetch when the
/// server version is newer than the local cache, otherwise the cache, and the
/// app-bundled JSON whenever the network/provider fails.
///
/// Note: ContentBundle is not Codable (it has no Codable conformance in CoastalCore),
/// so the cache is stored as a flat DTO containing the Codable species and protocols arrays.
@MainActor
final class ContentStore {
    /// Flat DTO used only for disk caching; keeps caching independent of CoastalCore Codability.
    private struct CachedDTO: Codable {
        let version: Int
        let species: [Species]
        let protocols: [ResponseProtocol]

        init(version: Int, bundle: ContentBundle) {
            self.version = version
            self.species = bundle.species
            self.protocols = bundle.protocols
        }

        var bundle: ContentBundle {
            ContentBundle(species: species, protocols: protocols)
        }
    }

    private let cacheURL: URL

    init(cacheURL: URL = ContentStore.defaultCacheURL()) {
        self.cacheURL = cacheURL
    }

    /// Content already on the device (cache, else bundled). Never waits on the network.
    func localBundle() -> ContentBundle {
        loadCache()?.bundle
            ?? (try? ContentBundle.loadBundled())
            ?? ContentBundle(species: [], protocols: [])
    }

    func resolvedBundle(using provider: ContentProvider) async -> ContentBundle {
        let cached = loadCache()
        do {
            let serverVersion = try await provider.currentVersion()
            if let cached, cached.version >= serverVersion { return cached.bundle }
            let fresh = try await provider.fetchContent()
            saveCache(CachedDTO(version: serverVersion, bundle: fresh))
            return fresh
        } catch {
            return localBundle()
        }
    }

    // MARK: - Cache I/O

    private func loadCache() -> CachedDTO? {
        guard let data = try? Data(contentsOf: cacheURL) else { return nil }
        // Version 0 is the bundled content; a saved copy would hide updates shipped with the app.
        guard let dto = try? JSONDecoder().decode(CachedDTO.self, from: data), dto.version > 0 else { return nil }
        return dto
    }

    private func saveCache(_ dto: CachedDTO) {
        guard let data = try? JSONEncoder().encode(dto) else { return }
        try? data.write(to: cacheURL, options: .atomic)
    }

    nonisolated static func defaultCacheURL() -> URL {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("coastal-content.json")
    }
}
