import Foundation
import UserNotifications

final class NotificationManager: NSObject, UNUserNotificationCenterDelegate {
    static let shared = NotificationManager()

    private let center = UNUserNotificationCenter.current()
    private let idPrefix = "boss-spawn-"
    private let leadSeconds: TimeInterval = 5 * 60
    private let maxScheduled = 40

    private override init() {
        super.init()
        center.delegate = self
    }

    func requestAuthorizationIfNeeded() async {
        let settings = await center.notificationSettings()
        guard settings.authorizationStatus == .notDetermined else { return }
        _ = try? await center.requestAuthorization(options: [.alert, .sound])
    }

    /// Replaces all pending boss notifications with the current list (5 min before spawn).
    func reschedule(for items: [PublicBossItem]) async {
        let settings = await center.notificationSettings()
        guard settings.authorizationStatus == .authorized
                || settings.authorizationStatus == .provisional else { return }

        let pending = await center.pendingNotificationRequests()
        let oldIds = pending.map { $0.identifier }.filter { $0.hasPrefix(idPrefix) }
        if !oldIds.isEmpty {
            center.removePendingNotificationRequests(withIdentifiers: oldIds)
        }

        let now = Date()
        var candidates: [(item: PublicBossItem, spawn: Date, interval: TimeInterval)] = []
        for item in items {
            guard let iso = item.nextSpawnAt, let spawn = DateUtils.parseInstant(iso) else { continue }
            let interval = spawn.addingTimeInterval(-leadSeconds).timeIntervalSince(now)
            if interval > 1 {
                candidates.append((item: item, spawn: spawn, interval: interval))
            }
        }
        candidates.sort { $0.spawn < $1.spawn }

        for candidate in candidates.prefix(maxScheduled) {
            let item = candidate.item
            let short = OverlayFormatter.shortServer(item.serverName)
            let content = UNMutableNotificationContent()
            content.title = "\(item.bossName) spawns in 5 min"
            content.body = "\(short) \u{00B7} \(item.chance)% \u{00B7} \(OverlayFormatter.formatHHMM(candidate.spawn))"
            content.sound = .default

            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: candidate.interval, repeats: false)
            let identifier = "\(idPrefix)\(Int(candidate.spawn.timeIntervalSince1970))-\(item.serverName)-\(item.bossName)"
            let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)
            try? await center.add(request)
        }
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .list, .sound]
    }
}
