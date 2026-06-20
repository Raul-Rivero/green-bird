import Foundation
import Supabase
import CoastalCore

public struct SupabaseContentProvider: ContentProvider {
    private struct VersionRow: Decodable { let version: Int }
    private let client: SupabaseClient

    public init(client: SupabaseClient) { self.client = client }

    public func currentVersion() async throws -> Int {
        let row: VersionRow = try await client
            .from("content_version").select("version").single().execute().value
        return row.version
    }

    public func fetchContent() async throws -> ContentBundle {
        let speciesRows: [SpeciesRow] = try await client
            .from("species").select().execute().value
        let protocolRows: [ProtocolRow] = try await client
            .from("response_protocols").select().execute().value
        return ContentBundle(
            species: try speciesRows.map { try $0.toValue() },
            protocols: try protocolRows.map { try $0.toValue() }
        )
    }
}
