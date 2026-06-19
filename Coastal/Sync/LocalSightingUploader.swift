import Foundation
import CoastalCore

/// Plan-3 `SightingUploader`: no backend yet, so "upload" always succeeds.
/// Supabase replaces this in Plan 4 behind the same protocol.
struct LocalSightingUploader: SightingUploader {
    func upload(_ sighting: Sighting) async throws {
        // No-op success: the durable copy already lives in SwiftData.
    }
}
