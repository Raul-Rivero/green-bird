import Foundation
import Supabase
import CoastalCore

public struct SupabaseProfileProvider: ProfileProvider {
    private let client: SupabaseClient

    public init(client: SupabaseClient) { self.client = client }

    public func profile(for userID: UUID) async throws -> UserProfile {
        let row: ProfileRow = try await client
            .from("profiles")
            .select()
            .eq("id", value: userID)
            .single()
            .execute()
            .value
        return try row.toValue()
    }

    public func assignedTasks(for userID: UUID) async throws -> [VolunteerTask] {
        let rows: [TaskRow] = try await client
            .from("volunteer_tasks")
            .select()
            .eq("assigned_to_user_id", value: userID)
            .order("due_date", ascending: true)
            .execute()
            .value
        return try rows.map { try $0.toValue() }
    }
}
