import Foundation

/// Masalah KONFIGURASI di database (bukan masalah jaringan).
struct GameServerNotConfiguredError: LocalizedError {
    let message: String
    init(_ message: String) { self.message = message }
    var errorDescription: String? { message }
}

/// Active game server is read from `bot_configs.game_server` by GUILD_ID.
/// On network failure the last known value (local cache) is used, then the GAME_SERVER fallback.
/// If the guild/column is not configured, the cache is NOT used.
final class GameServerProvider {
    private static let lastServerKey = "last_known_game_server"

    private let turso: TursoRepository
    private let defaults: UserDefaults

    init(turso: TursoRepository, defaults: UserDefaults = .standard) {
        self.turso = turso
        self.defaults = defaults
    }

    func cached() -> String? {
        guard let value = defaults.string(forKey: Self.lastServerKey) else { return nil }
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    func resolve() async throws -> String {
        do {
            let server = try await fetch()
            defaults.set(server, forKey: Self.lastServerKey)
            return server
        } catch let error as GameServerNotConfiguredError {
            throw error
        } catch is CancellationError {
            throw CancellationError()
        } catch let error as URLError where error.code == .cancelled {
            throw error
        } catch {
            if let last = cached() { return last }
            let fallback = AppConfig.gameServer
            if !fallback.isEmpty { return fallback }
            throw error
        }
    }

    private func fetch() async throws -> String {
        let guildId = AppConfig.guildID
        if guildId.isEmpty {
            let fallback = AppConfig.gameServer
            if !fallback.isEmpty { return fallback }
            throw GameServerNotConfiguredError("GUILD_ID belum diatur (Info.plist).")
        }

        let rows = try await turso.executeQuery(
            "SELECT game_server FROM bot_configs WHERE guild_id = ? LIMIT 1",
            args: [guildId]
        )
        guard let row = rows.first else {
            throw GameServerNotConfiguredError(
                "GUILD_ID \"\(guildId)\" tidak ditemukan di tabel bot_configs."
            )
        }

        let server = row.stringAt(0)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if server.isEmpty {
            throw GameServerNotConfiguredError(
                "Guild \"\(guildId)\" ada di bot_configs, tapi kolom game_server masih kosong."
            )
        }
        return server
    }
}
