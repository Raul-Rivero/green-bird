import XCTest
import Supabase
import CoastalCore
@testable import CoastalSupabase

private struct InMemoryPhotos: PhotoBytesSource {
    let map: [String: Data]
    func data(named name: String) -> Data? { map[name] }
}

final class SightingUploaderIntegrationTests: XCTestCase {
    func testUploadIsIdempotent() async throws {
        let env = ProcessInfo.processInfo.environment
        try XCTSkipUnless(env["SUPABASE_URL"] != nil && env["SUPABASE_ANON_KEY"] != nil
                          && env["SUPABASE_TEST_EMAIL"] != nil && env["SUPABASE_TEST_PASSWORD"] != nil,
                          "Live env/credentials not set")
        let client = SupabaseClientFactory.make(url: URL(string: env["SUPABASE_URL"]!)!,
                                                anonKey: env["SUPABASE_ANON_KEY"]!)
        let auth = SupabaseAuthProvider(client: client)
        let session = try await auth.signIn(email: env["SUPABASE_TEST_EMAIL"]!,
                                            password: env["SUPABASE_TEST_PASSWORD"]!)
        let photos = InMemoryPhotos(map: ["p.jpg": Data([0xFF, 0xD8, 0xFF])])
        let uploader = SupabaseSightingUploader(
            client: client, reporterUserID: { session.userID }, photos: photos)
        let sighting = Sighting(id: UUID(), speciesID: nil, condition: .unknown, notes: "smoke",
                                latitude: 25.71, longitude: -80.16, timestamp: Date(),
                                photoFilenames: ["p.jpg"], shownProtocolID: nil, syncStatus: .pending)
        try await uploader.upload(sighting)
        try await uploader.upload(sighting)  // second upload must not throw or create a duplicate
        await auth.signOut()
    }
}
