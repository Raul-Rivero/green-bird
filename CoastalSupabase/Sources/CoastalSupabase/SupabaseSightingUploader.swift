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
        if let owner = sighting.reporterUserID, owner != uid { throw UploaderError.differentReporter }

        let files = availablePhotos(for: sighting, userID: uid)
        for file in files {
            _ = try await client.storage.from(bucket).upload(
                file.path,
                data: file.data,
                options: FileOptions(contentType: "image/jpeg", upsert: true))
        }

        let row = SightingRow(from: sighting, reporterUserID: uid, photoPaths: files.map(\.path))
        try await client.from("sightings").upsert(row, onConflict: "id").execute()
    }

    /// Photos still on disk, with their storage paths. The user folder must be lowercase
    /// to match `auth.uid()::text` in the storage policy.
    func availablePhotos(for sighting: Sighting, userID: UUID) -> [(path: String, data: Data)] {
        sighting.photoFilenames.compactMap { name in
            guard let data = photos.data(named: name) else { return nil }
            return ("\(userID.uuidString.lowercased())/\(sighting.id.uuidString.lowercased())/\(name)", data)
        }
    }

    enum UploaderError: Error { case notSignedIn, differentReporter }
}
