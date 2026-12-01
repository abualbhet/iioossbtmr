import SwiftUI

@main
struct BossTimerApp: App {
    @StateObject private var store = BossTimerStore()

    init() {
        _ = NotificationManager.shared
    }

    var body: some Scene {
        WindowGroup {
            MainView()
                .environmentObject(store)
                .preferredColorScheme(.dark)
        }
    }
}
