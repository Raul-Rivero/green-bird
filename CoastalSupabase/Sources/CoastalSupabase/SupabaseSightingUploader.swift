import Foundation
import Supabase
import CoastalCore

// SDK adjustment (supabase-swift 2.48.0):
//   Storage upload: `upload(_ path: String, data: Data, options:)` — unlabelled path, `data:` label
//   (brief used `upload(path:file:options:)` which does not exist in 2.x)
//   PostgREST upsert: `try client.from(...).upsert(row, onConflict: "id")` is synchronous throws,
//   returning PostgrestFilterBuilder; `.execute()` is async throws.

public struct SupabaseSightingUploader: SightingUploader {
    private let client: SupabaseClient
    private let reporterUserID: @Sendable () async -> UUID?
    private let photos: PhotoBytesSource
    private let bucket = "sighting-photos"

    public init(client: SupabaseClient,
                reporterUserID: @escaping @Sendable () async -> UUID?,
                photos: PhotoBytesSource) {
        self.client = client
        self.reporterUserID = reporterUserID
        self.photos = photos
    }

    public func upload(_ sighting: Sighting) async throws {
        guard let uid = await reporterUserID() else { throw UploaderError.notSignedIn }

        var paths: [String] = []
        for name in sighting.photoFilenames {
            let path = "\(uid.uuidString)/\(sighting.id.uuidString)/\(name)"
            if let bytes = photos.data(named: name) {
                _ = try await client.storage.from(bucket).upload(
                    path,
                    data: bytes,
                    options: FileOptions(contentType: "image/jpeg", upsert: true))
            }
            paths.append(path)
        }

        let row = SightingRow(from: sighting, reporterUserID: uid, photoPaths: paths)
        try await client.from("sightings").upsert(row, onConflict: "id").execute()
    }

    enum UploaderError: Error { case notSignedIn }
}
