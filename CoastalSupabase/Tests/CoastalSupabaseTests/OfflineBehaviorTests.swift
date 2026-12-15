import XCTest
import Supabase
import CoastalCore
@testable import CoastalSupabase

/// Answers the SDK's HTTP requests locally so the providers run without a project.
private final class FakeServer: URLProtocol {
    static let userID = UUID(uuidString: "A1E1B350-0000-4000-8000-00000000ABCD")!
    nonisolated(unsafe) static var tokenLifetime = 3600
    nonisolated(unsafe) static var requests: [URLRequest] = []

    static func reset() { tokenLifetime = 3600; requests = [] }

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func stopLoading() {}

    override func startLoading() {
        Self.requests.append(request)
        let url = request.url!
        if url.query?.contains("grant_type=refresh_token") == true {
            client?.urlProtocol(self, didFailWithError: URLError(.notConnectedToInternet))
            return
        }
        let body: String
        if url.path.hasSuffix("/token") {
            let expiry = Int(Date().timeIntervalSince1970) + Self.tokenLifetime
            body = """
            {"access_token":"t","token_type":"bearer","expires_in":\(Self.tokenLifetime),
             "expires_at":\(expiry),"refresh_token":"r",
             "user":{"id":"\(Self.userID.uuidString.lowercased())","aud":"authenticated",
             "app_metadata":{},"user_metadata":{},
             "created_at":"2026-01-01T00:00:00Z","updated_at":"2026-01-01T00:00:00Z"}}
            """
        } else if url.path.contains("/storage/") {
            body = #"{"Key":"k","Id":"a1e1b350-0000-4000-8000-00000000abcd"}"#
        } else {
            body = "[]"
        }
        let response = HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil,
                                       headerFields: ["Content-Type": "application/json"])!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: Data(body.utf8))
        client?.urlProtocolDidFinishLoading(self)
    }
}

private final class MemoryStorage: AuthLocalStorage, @unchecked Sendable {
    private let lock = NSLock()
    private var values: [String: Data] = [:]
    func store(key: String, value: Data) throws { lock.withLock { values[key] = value } }
    func retrieve(key: String) throws -> Data? { lock.withLock { values[key] } }
    func remove(key: String) throws { lock.withLock { values[key] = nil } }
}

private struct OnePhoto: PhotoBytesSource {
    func data(named name: String) -> Data? { name == "p.jpg" ? Data([0xFF, 0xD8, 0xFF]) : nil }
}

final class OfflineBehaviorTests: XCTestCase {
    override func setUp() { FakeServer.reset() }

    private func makeClient() -> SupabaseClient {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [FakeServer.self]
        return SupabaseClient(
            supabaseURL: URL(string: "https://test.supabase.co")!, supabaseKey: "anon",
            options: SupabaseClientOptions(
                auth: .init(storage: MemoryStorage(), autoRefreshToken: false),
                global: .init(session: URLSession(configuration: config))))
    }

    private func sighting(photos: [String], reporter: UUID? = nil) -> Sighting {
        Sighting(speciesID: nil, condition: .unknown, notes: "", photoFilenames: photos,
                 reporterUserID: reporter)
    }

    func testExpiredTokenOfflineStillCountsAsSignedIn() async throws {
        FakeServer.tokenLifetime = -60
        let provider = SupabaseAuthProvider(client: makeClient())
        _ = try await provider.signIn(email: "a@b.org", password: "pw")
        let session = await provider.currentSession()
        XCTAssertEqual(session?.userID, FakeServer.userID)
    }

    func testPhotoFolderMatchesLowercaseUserIDInStorageRule() async throws {
        let uploader = SupabaseSightingUploader(
            client: makeClient(), reporterUserID: { FakeServer.userID }, photos: OnePhoto())
        try await uploader.upload(sighting(photos: ["p.jpg"]))
        let path = try XCTUnwrap(FakeServer.requests.first { $0.url!.path.contains("/storage/") }).url!.path
        XCTAssertTrue(path.contains("/sighting-photos/\(FakeServer.userID.uuidString.lowercased())/"), path)
    }

    func testReportFromAnotherVolunteerIsNotUploaded() async throws {
        let uploader = SupabaseSightingUploader(
            client: makeClient(), reporterUserID: { FakeServer.userID }, photos: OnePhoto())
        do {
            try await uploader.upload(sighting(photos: ["p.jpg"], reporter: UUID()))
            XCTFail("Expected the upload to be refused")
        } catch {}
        XCTAssertTrue(FakeServer.requests.isEmpty)
    }

    func testMissingPhotoFileIsNotListedInTheReport() {
        let uid = FakeServer.userID
        let uploader = SupabaseSightingUploader(
            client: makeClient(), reporterUserID: { uid }, photos: OnePhoto())
        let files = uploader.availablePhotos(for: sighting(photos: ["gone.jpg", "p.jpg"]), userID: uid)
        XCTAssertEqual(files.count, 1)
        XCTAssertTrue(files[0].path.hasSuffix("/p.jpg"))
    }
}
