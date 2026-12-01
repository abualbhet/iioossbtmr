import Foundation

enum AppConfig {
    static func string(for key: String) -> String {
        guard let raw = Bundle.main.object(forInfoDictionaryKey: key) as? String else { return "" }
        let value = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        // Unresolved build-setting placeholder => treat as missing.
        if value.hasPrefix("$(") || value.hasPrefix("${") { return "" }
        return value
    }

    static var tursoURL: String { string(for: "TURSO_URL") }
    static var tursoToken: String { string(for: "TURSO_TOKEN") }
    static var guildID: String { string(for: "GUILD_ID") }
    static var gameServer: String { string(for: "GAME_SERVER") }
}
