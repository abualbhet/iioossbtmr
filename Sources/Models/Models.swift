import Foundation

struct Boss {
    let id: Int64
    let name: String
    let type: String
    let respawnMinutes: Int64?
    let spawnSchedule: String?
    let chance: Int64
}

struct BossKillLog {
    let id: Int64
    let bossId: Int64
    let gameServer: String
    let killedAt: String
}

struct MaintenanceSchedule {
    let id: Int64
    let scheduledAt: String
}

struct PublicBossItem: Equatable {
    let bossName: String
    let chance: Int64
    let status: String
    let nextSpawnAt: String?
    let serverName: String
}

struct PublicBossResponse {
    let success: Bool
    let server: String
    let targetServer: String?
    let active: [PublicBossItem]
    let inactive: [PublicBossItem]
}

struct BossSpawnSchedule {
    let days: [Int]
    let times: [String]
    let isInvasionOnly: Bool
}

struct DisplayRow: Identifiable {
    let id: String
    let shortServer: String
    /// 0xRRGGBB
    let serverColor: UInt32
    let spawnAt: Date
    let timeText: String
    let nameText: String
    let chanceText: String
    let statusText: String
}

enum TourHeaderColor {
    case hot
    case upcoming
    case breakTime
}

struct DisplayTour: Identifiable {
    let id: Int
    let headerLines: [String]
    let headerColor: TourHeaderColor
    let rows: [DisplayRow]
}

enum ConnectionStatus {
    case connecting
    case live
    case reconnecting
}
