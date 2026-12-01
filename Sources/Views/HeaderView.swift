import SwiftUI

struct HeaderView: View {
    let homeServer: String
    let targetServer: String?
    let status: ConnectionStatus
    let lastSync: Date?

    private static let timeFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone.autoupdatingCurrent
        f.dateFormat = "HH:mm:ss"
        return f
    }()

    private static let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone.autoupdatingCurrent
        f.dateFormat = "EEE, d MMM yyyy"
        return f
    }()

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("BossTimer")
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.textPrimary)
                    serverLine
                }
                Spacer(minLength: 8)
                StatusBadge(status: status)
            }

            TimelineView(.periodic(from: .now, by: 1)) { context in
                clockCard(context.date)
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .padding(.bottom, 12)
    }

    @ViewBuilder
    private var serverLine: some View {
        HStack(spacing: 6) {
            if homeServer.isEmpty {
                Text("Resolving server\u{2026}")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(Theme.textSecondary)
            } else {
                chip(text: homeServer, color: Theme.live)
            }
            if let target = targetServer {
                chip(text: "\u{2694} Invasion \u{2192} \(target)", color: Theme.hot)
            }
        }
    }

    private func chip(text: String, color: Color) -> some View {
        Text(text)
            .font(.caption.weight(.semibold))
            .foregroundStyle(color)
            .padding(.horizontal, 9)
            .padding(.vertical, 4)
            .background(Capsule().fill(color.opacity(0.15)))
            .overlay(Capsule().stroke(color.opacity(0.35), lineWidth: 1))
    }

    private func clockCard(_ date: Date) -> some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 2) {
                Text(Self.timeFormatter.string(from: date))
                    .font(.system(size: 36, weight: .bold, design: .monospaced))
                    .foregroundStyle(Theme.textPrimary)
                Text(Self.dateFormatter.string(from: date))
                    .font(.caption.weight(.medium))
                    .foregroundStyle(Theme.textSecondary)
            }
            Spacer(minLength: 8)
            VStack(alignment: .trailing, spacing: 3) {
                Text(timezoneText(date))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.textSecondary)
                    .multilineTextAlignment(.trailing)
                Text(syncText(date))
                    .font(.caption2)
                    .foregroundStyle(Theme.textSecondary.opacity(0.8))
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Theme.card)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(Theme.cardBorder, lineWidth: 1)
        )
    }

    private func timezoneText(_ date: Date) -> String {
        let tz = TimeZone.current
        let secs = tz.secondsFromGMT(for: date)
        let sign = secs >= 0 ? "+" : "-"
        let a = abs(secs)
        let hhmm = String(format: "%02d:%02d", a / 3600, (a % 3600) / 60)
        return "\(tz.identifier)\nUTC\(sign)\(hhmm)"
    }

    private func syncText(_ now: Date) -> String {
        guard let last = lastSync else { return "Not synced yet" }
        let s = max(0, Int(now.timeIntervalSince(last)))
        if s < 60 { return "Synced \(s)s ago" }
        return "Synced \(s / 60)m ago"
    }
}
