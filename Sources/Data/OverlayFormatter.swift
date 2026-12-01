import Foundation

enum OverlayFormatter {
    /// 0xRRGGBB
    private static let serverPalette: [UInt32] = [
        0xf87171, // Merah
        0x60a5fa, // Biru terang
        0xfbbf24, // Kuning
        0xa78bfa, // Ungu
        0xf472b6, // Pink
        0x06b6d4, // Cyan
        0xfb923c  // Oranye
    ]
    static let homeServerColor: UInt32 = 0x10b981
    static let unknownServerColor: UInt32 = 0x71717a

    static let defaultTourLimit = 5

    private static let hhmmFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.calendar = Calendar(identifier: .gregorian)
        f.timeZone = TimeZone.autoupdatingCurrent
        f.dateFormat = "HH:mm"
        return f
    }()

    static func shortServer(_ fullName: String?) -> String {
        guard let name = fullName, !name.isEmpty, name != "Unknown", let first = name.first else {
            return "??"
        }
        let digits = name.filter { $0.isWholeNumber }
        return "\(first)\(digits)"
    }

    private static func stableHash(_ str: String) -> UInt64 {
        var h: UInt64 = 0
        for c in str.utf16 {
            h = (h &* 31 &+ UInt64(c)) & 0xFFFF_FFFF
        }
        return h
    }

    static func colorForServer(_ short: String, homeServerShort: String) -> UInt32 {
        if short == homeServerShort { return homeServerColor }
        if short.isEmpty || short == "??" { return unknownServerColor }
        let idx = Int(stableHash(short) % UInt64(serverPalette.count))
        return serverPalette[idx]
    }

    static func formatHHMM(_ date: Date) -> String {
        hhmmFormatter.string(from: date)
    }

    static func formatHHMM(iso: String) -> String {
        guard let date = DateUtils.parseInstant(iso) else { return "--:--" }
        return formatHHMM(date)
    }

    static func diffMinutesFromNow(_ date: Date, now: Date = Date()) -> Double {
        date.timeIntervalSince(now) / 60.0
    }

    static func buildTours(
        active: [PublicBossItem],
        homeServer: String,
        tourLimit: Int = defaultTourLimit,
        now: Date = Date()
    ) -> [DisplayTour] {
        if active.isEmpty { return [] }
        let homeServerShort = shortServer(homeServer)

        typealias Timed = (item: PublicBossItem, date: Date)
        let timed: [Timed] = active.compactMap { item -> Timed? in
            guard let s = item.nextSpawnAt, let d = DateUtils.parseInstant(s) else { return nil }
            return (item: item, date: d)
        }

        var rawTours: [[Timed]] = []
        var current: [Timed] = []

        for entry in timed {
            guard let last = current.last else {
                current.append(entry)
                continue
            }
            if entry.date.timeIntervalSince(last.date) / 60.0 <= 15 {
                current.append(entry)
            } else {
                rawTours.append(current)
                current = [entry]
            }
        }
        if !current.isEmpty { rawTours.append(current) }

        var result: [DisplayTour] = []
        for (i, tour) in rawTours.prefix(max(0, tourLimit)).enumerated() {
            let firstSpawn = tour[0].date
            let startStr = formatHHMM(firstSpawn)
            let diffM = diffMinutesFromNow(firstSpawn, now: now)

            let headerLines: [String]
            let headerColor: TourHeaderColor

            if i == 0 && diffM <= 15 {
                headerLines = ["\u{1F525} TOUR [\(startStr)]"]
                headerColor = .hot
            } else if i == 0 {
                let minutesLeft = max(0, Int(diffM))
                headerLines = [
                    "\u{2615} BREAK TIME - \(minutesLeft)m",
                    "\u{23F3} NEXT TOUR [\(startStr)]"
                ]
                headerColor = .breakTime
            } else {
                headerLines = ["\u{23F3} UPCOMING [\(startStr)]"]
                headerColor = .upcoming
            }

            var rows: [DisplayRow] = []
            for (r, entry) in tour.enumerated() {
                let item = entry.item
                let short = shortServer(item.serverName)
                let trimmedName = item.bossName.trimmingCharacters(in: .whitespacesAndNewlines)
                let trimmedStatus = item.status.trimmingCharacters(in: .whitespacesAndNewlines)
                rows.append(
                    DisplayRow(
                        id: "\(i)-\(r)",
                        shortServer: short,
                        serverColor: colorForServer(short, homeServerShort: homeServerShort),
                        spawnAt: entry.date,
                        timeText: formatHHMM(entry.date),
                        nameText: trimmedName.isEmpty ? "Unknown" : item.bossName,
                        chanceText: "\(item.chance)%",
                        statusText: trimmedStatus.isEmpty ? "\u{27F3}" : item.status
                    )
                )
            }

            result.append(
                DisplayTour(id: i, headerLines: headerLines, headerColor: headerColor, rows: rows)
            )
        }
        return result
    }
}
