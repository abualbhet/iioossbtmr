import SwiftUI

struct TourCardView: View {
    let tour: DisplayTour
    let now: Date

    private var accent: Color {
        switch tour.headerColor {
        case .hot: return Theme.hot
        case .upcoming: return Theme.upcoming
        case .breakTime: return Theme.breakTime
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 3) {
                ForEach(Array(tour.headerLines.enumerated()), id: \.offset) { index, line in
                    Text(line)
                        .font(index == 0 ? .subheadline.weight(.bold) : .caption.weight(.semibold))
                        .foregroundStyle(index == 0 ? accent : Theme.textSecondary)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(accent.opacity(0.12))

            ForEach(Array(tour.rows.enumerated()), id: \.element.id) { index, row in
                BossRowView(row: row, now: now)
                if index < tour.rows.count - 1 {
                    Divider()
                        .overlay(Theme.cardBorder)
                        .padding(.leading, 14)
                }
            }
        }
        .background(Theme.card)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(accent.opacity(0.35), lineWidth: 1)
        )
        .shadow(color: accent.opacity(tour.headerColor == .hot ? 0.25 : 0), radius: 12, x: 0, y: 4)
    }
}
