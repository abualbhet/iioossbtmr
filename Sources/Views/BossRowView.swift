import SwiftUI

struct BossRowView: View {
    let row: DisplayRow
    let now: Date

    private var serverColor: Color { Color(hex: row.serverColor) }
    private var remaining: TimeInterval { row.spawnAt.timeIntervalSince(now) }

    private var countdownText: String {
        if remaining <= 0 { return "NOW" }
        let total = Int(remaining.rounded(.up))
        let h = total / 3600
        let m = (total % 3600) / 60
        let s = total % 60
        if h > 0 { return String(format: "%d:%02d:%02d", h, m, s) }
        return String(format: "%02d:%02d", m, s)
    }

    private var countdownColor: Color {
        if remaining <= 60 { return Theme.danger }
        if remaining <= 300 { return Theme.warning }
        return Theme.textPrimary
    }

    var body: some View {
        HStack(spacing: 12) {
            Text(row.shortServer)
                .font(.system(size: 13, weight: .heavy, design: .rounded))
                .foregroundStyle(serverColor)
                .frame(width: 40, height: 30)
                .background(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(serverColor.opacity(0.16))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .stroke(serverColor.opacity(0.4), lineWidth: 1)
                )

            VStack(alignment: .leading, spacing: 3) {
                Text(row.nameText)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(1)
                HStack(spacing: 6) {
                    Text(row.timeText)
                        .monospacedDigit()
                    Text("\u{00B7}")
                    Text(row.chanceText)
                }
                .font(.caption)
                .foregroundStyle(Theme.textSecondary)
            }

            Spacer(minLength: 6)

            Text(row.statusText)
                .font(.footnote)

            Text(countdownText)
                .font(.system(size: 17, weight: .bold, design: .monospaced))
                .foregroundStyle(countdownColor)
                .frame(minWidth: 74, alignment: .trailing)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .overlay(alignment: .leading) {
            Rectangle()
                .fill(serverColor)
                .frame(width: 3)
        }
    }
}
