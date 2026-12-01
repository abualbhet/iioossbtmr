import Foundation

final class TursoRepository {
    private let client: TursoClient
    private let calendar: Calendar

    init(client: TursoClient = TursoClient(rawURL: AppConfig.tursoURL, token: AppConfig.tursoToken)) {
        self.client = client
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = DateUtils.gameTimeZone
        self.calendar = cal
    }

    func executeQuery(_ sql: String, args: [Any?] = []) async throws -> [TursoRow] {
        try await client.execute(sql, args: args)
    }

    func getPublicBossTimers(gameServer: String) async throws -> PublicBossResponse {
        let allBosses = try await queryAllBosses()
        let now = Date()
        // Java: dayOfWeek.value % 7 => Sunday = 0 ... Saturday = 6
        let currentDayOfWeek = calendar.component(.weekday, from: now) - 1
        let dayComps = calendar.dateComponents([.year, .month, .day], from: now)

        let targetServer = try await queryActiveInvasionTarget(gameServer: gameServer)
        let isInvading = targetServer != nil
        var servers = [gameServer]
        if let target = targetServer { servers.append(target) }

        let nonEventBossIds = allBosses.filter { $0.type != "event" }.map { $0.id }
        let lastMaintenanceAt = try await queryLatestMaintenanceBeforeNow()
        let lastKillMap = try await queryLastKillMap(
            nonEventBossIds: nonEventBossIds,
            servers: servers,
            lastMaintenanceAt: lastMaintenanceAt
        )

        func processServerBosses(_ serverName: String) -> (active: [PublicBossItem], inactive: [PublicBossItem]) {
            var active: [PublicBossItem] = []
            var inactive: [PublicBossItem] = []

            for boss in allBosses {
                if boss.type == "event" {
                    guard let scheduleJson = boss.spawnSchedule,
                          let schedule = try? parseSpawnSchedule(scheduleJson) else { continue }
                    if !schedule.days.isEmpty && !schedule.days.contains(currentDayOfWeek) { continue }
                    if schedule.isInvasionOnly && !isInvading { continue }

                    var nextSpawnAt: Date?
                    for time in schedule.times.sorted() {
                        let parts = time.components(separatedBy: ":")
                        if parts.count < 2 { continue }
                        guard let hour = Int(parts[0]),
                              let minute = Int(parts[1]),
                              (0...23).contains(hour),
                              (0...59).contains(minute) else { continue }
                        var comps = dayComps
                        comps.hour = hour
                        comps.minute = minute
                        comps.second = 0
                        comps.nanosecond = 0
                        guard let candidate = calendar.date(from: comps) else { continue }
                        if candidate > now {
                            nextSpawnAt = candidate
                            break
                        }
                    }

                    if let spawn = nextSpawnAt {
                        active.append(
                            PublicBossItem(
                                bossName: boss.name,
                                chance: boss.chance,
                                status: "\u{1F4C5}",
                                nextSpawnAt: DateUtils.isoString(spawn),
                                serverName: serverName
                            )
                        )
                    } else {
                        inactive.append(
                            PublicBossItem(
                                bossName: boss.name,
                                chance: boss.chance,
                                status: "\u{274C}",
                                nextSpawnAt: nil,
                                serverName: serverName
                            )
                        )
                    }
                } else {
                    guard let lastKill = lastKillMap["\(boss.id)|\(serverName)"],
                          let respawnMinutes = boss.respawnMinutes,
                          respawnMinutes > 0 else {
                        inactive.append(
                            PublicBossItem(
                                bossName: boss.name,
                                chance: boss.chance,
                                status: "\u{274C}",
                                nextSpawnAt: nil,
                                serverName: serverName
                            )
                        )
                        continue
                    }

                    guard let killedAt = DateUtils.parseInstant(lastKill) ?? DateUtils.parseNaive(lastKill) else {
                        inactive.append(
                            PublicBossItem(
                                bossName: boss.name,
                                chance: boss.chance,
                                status: "\u{274C}",
                                nextSpawnAt: nil,
                                serverName: serverName
                            )
                        )
                        continue
                    }

                    let step = TimeInterval(respawnMinutes) * 60
                    var nextSpawn = killedAt.addingTimeInterval(step)
                    var statusIcon = "\u{2713}"
                    while now > nextSpawn.addingTimeInterval(60) {
                        nextSpawn = nextSpawn.addingTimeInterval(step)
                        statusIcon = "\u{21BB}"
                    }

                    active.append(
                        PublicBossItem(
                            bossName: boss.name,
                            chance: boss.chance,
                            status: statusIcon,
                            nextSpawnAt: DateUtils.isoString(nextSpawn),
                            serverName: serverName
                        )
                    )
                }
            }
            return (active, inactive)
        }

        let home = processServerBosses(gameServer)
        var combinedActive = home.active
        var combinedInactive = home.inactive

        if isInvading, let target = targetServer {
            let other = processServerBosses(target)
            combinedActive.append(contentsOf: other.active)
            combinedInactive.append(contentsOf: other.inactive)
        }

        // Stable sort by next spawn (nil => last).
        let sortedActive = combinedActive.enumerated().sorted { a, b in
            let ta = a.element.nextSpawnAt.flatMap { DateUtils.parseInstant($0) } ?? Date.distantFuture
            let tb = b.element.nextSpawnAt.flatMap { DateUtils.parseInstant($0) } ?? Date.distantFuture
            if ta != tb { return ta < tb }
            return a.offset < b.offset
        }.map { $0.element }

        return PublicBossResponse(
            success: true,
            server: gameServer,
            targetServer: targetServer,
            active: sortedActive,
            inactive: combinedInactive
        )
    }

    private func queryAllBosses() async throws -> [Boss] {
        let rows = try await executeQuery(
            "SELECT id, name, type, respawn_minutes, spawn_schedule, chance FROM bosses"
        )
        return rows.map { row in
            Boss(
                id: row.longAt(0) ?? 0,
                name: row.stringAt(1) ?? "",
                type: row.stringAt(2) ?? "field",
                respawnMinutes: row.longAt(3),
                spawnSchedule: row.stringAt(4),
                chance: row.longAt(5) ?? 100
            )
        }
    }

    private func queryActiveInvasionTarget(gameServer: String) async throws -> String? {
        let rows = try await executeQuery(
            "SELECT target_server FROM invasion_logs WHERE status = 'active' AND home_server = ? LIMIT 1",
            args: [gameServer]
        )
        return rows.first?.stringAt(0)
    }

    private func queryLatestMaintenanceBeforeNow() async throws -> String? {
        let nowUtcIso = DateUtils.isoString(Date())
        let rows = try await executeQuery(
            "SELECT scheduled_at FROM maintenance_schedules WHERE scheduled_at <= ? ORDER BY scheduled_at DESC LIMIT 1",
            args: [nowUtcIso]
        )
        return rows.first?.stringAt(0)
    }

    private func queryLastKillMap(
        nonEventBossIds: [Int64],
        servers: [String],
        lastMaintenanceAt: String?
    ) async throws -> [String: String] {
        if nonEventBossIds.isEmpty { return [:] }

        let idPlaceholders = nonEventBossIds.map { _ in "?" }.joined(separator: ",")
        let serverPlaceholders = servers.map { _ in "?" }.joined(separator: ",")
        var args: [Any?] = []
        for id in nonEventBossIds { args.append(id) }
        for server in servers { args.append(server) }

        var sql = "SELECT boss_id, game_server, killed_at FROM boss_kill_logs " +
            "WHERE boss_id IN (\(idPlaceholders)) AND game_server IN (\(serverPlaceholders))"
        if let maintenance = lastMaintenanceAt {
            sql += " AND killed_at > ?"
            args.append(maintenance)
        }
        sql += " ORDER BY killed_at DESC"

        let rows = try await executeQuery(sql, args: args)
        var map: [String: String] = [:]
        for row in rows {
            guard let bossId = row.longAt(0),
                  let server = row.stringAt(1),
                  let killedAt = row.stringAt(2) else { continue }
            let key = "\(bossId)|\(server)"
            if map[key] == nil { map[key] = killedAt }
        }
        return map
    }

    private func parseSpawnSchedule(_ json: String) throws -> BossSpawnSchedule {
        guard let data = json.data(using: .utf8),
              let obj = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw TursoError.invalidResponse
        }

        var days: [Int] = []
        if let arr = obj["days"] as? [Any] {
            for element in arr {
                guard let n = element as? NSNumber else { throw TursoError.invalidResponse }
                days.append(n.intValue)
            }
        }

        var times: [String] = []
        if let arr = obj["times"] as? [Any] {
            for element in arr {
                if let s = element as? String {
                    times.append(s)
                } else if let n = element as? NSNumber {
                    times.append(n.stringValue)
                } else {
                    throw TursoError.invalidResponse
                }
            }
        }

        let isInvasionOnly = (obj["isInvasionOnly"] as? Bool) ?? false
        return BossSpawnSchedule(days: days, times: times, isInvasionOnly: isInvasionOnly)
    }
}
