import Foundation

/// Fetches encyclopedia content (species + response protocols). Implemented by
/// a bundled-JSON stub here, by Supabase in CoastalSupabase.
public protocol ContentProvider: Sendable {
    /// Monotonic content version on the server. `0` for the bundled stub.
    func currentVersion() async throws -> Int
    /// Full species + protocols payload.
    func fetchContent() async throws -> ContentBundle
}

/// Offline default: serves the JSON shipped in the app bundle.
public struct BundledContentProvider: ContentProvider {
    public init() {}
    public func currentVersion() async throws -> Int { 0 }
    public func fetchContent() async throws -> ContentBundle {
        try ContentBundle.loadBundled()
    }
}
