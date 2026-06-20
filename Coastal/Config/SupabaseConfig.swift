import Foundation

enum SupabaseConfig {
    static func load() -> (url: URL, anonKey: String)? {
        let info = Bundle.main.infoDictionary
        guard let urlStr = info?["SUPABASE_URL"] as? String,
              let key = info?["SUPABASE_ANON_KEY"] as? String,
              let url = URL(string: urlStr),
              let host = url.host, host != "placeholder.supabase.co",
              key != "placeholder", !key.isEmpty else { return nil }
        return (url, key)
    }
}
