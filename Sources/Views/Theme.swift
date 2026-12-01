import SwiftUI

extension Color {
    init(hex: UInt32) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255.0,
            green: Double((hex >> 8) & 0xFF) / 255.0,
            blue: Double(hex & 0xFF) / 255.0,
            opacity: 1
        )
    }
}

enum Theme {
    static let backgroundTop = Color(hex: 0x09090b)
    static let backgroundBottom = Color(hex: 0x12121a)
    static let card = Color(hex: 0x18181b)
    static let cardBorder = Color(hex: 0x27272a)
    static let textPrimary = Color(hex: 0xfafafa)
    static let textSecondary = Color(hex: 0xa1a1aa)
    static let hot = Color(hex: 0xf97316)
    static let upcoming = Color(hex: 0xa78bfa)
    static let breakTime = Color(hex: 0x60a5fa)
    static let live = Color(hex: 0x10b981)
    static let warning = Color(hex: 0xfbbf24)
    static let danger = Color(hex: 0xf87171)

    static var backgroundGradient: LinearGradient {
        LinearGradient(
            colors: [backgroundTop, backgroundBottom],
            startPoint: .top,
            endPoint: .bottom
        )
    }
}
