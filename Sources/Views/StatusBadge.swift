import SwiftUI

struct StatusBadge: View {
    let status: ConnectionStatus
    @State private var pulse = false

    private var color: Color {
        switch status {
        case .live: return Theme.live
        case .reconnecting: return Theme.warning
        case .connecting: return Theme.textSecondary
        }
    }

    private var label: String {
        switch status {
        case .live: return "Live"
        case .reconnecting: return "Reconnecting\u{2026}"
        case .connecting: return "Connecting\u{2026}"
        }
    }

    var body: some View {
        HStack(spacing: 6) {
            ZStack {
                Circle()
                    .fill(color.opacity(0.45))
                    .frame(width: 10, height: 10)
                    .scaleEffect(pulse ? 2.2 : 0.9)
                    .opacity(pulse ? 0 : 0.9)
                Circle()
                    .fill(color)
                    .frame(width: 8, height: 8)
            }
            .frame(width: 18, height: 18)

            Text(label)
                .font(.caption.weight(.semibold))
                .foregroundStyle(color)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(Capsule().fill(color.opacity(0.14)))
        .overlay(Capsule().stroke(color.opacity(0.35), lineWidth: 1))
        .animation(.easeInOut(duration: 0.3), value: status)
        .onAppear {
            withAnimation(.easeOut(duration: 1.3).repeatForever(autoreverses: false)) {
                pulse = true
            }
        }
    }
}
