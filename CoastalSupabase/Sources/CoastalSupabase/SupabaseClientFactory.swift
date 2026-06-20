import Foundation
import Supabase

public enum SupabaseClientFactory {
    public static func make(url: URL, anonKey: String) -> SupabaseClient {
        SupabaseClient(supabaseURL: url, supabaseKey: anonKey)
    }
}
