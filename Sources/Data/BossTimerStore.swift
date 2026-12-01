import Foundation
import SwiftUI

@MainActor
final class BossTimerStore: ObservableObject {
    @Published private(set) var active: [PublicBossItem] = []
    @Published private(set) var inactiveCount: Int = 0
    @Published private(set) var homeServer: String = ""
    @Published private(set) var targetServer: String?
    @Published private(set) var status: ConnectionStatus = .connecting
    @Published private(set) var errorMessage: String?
    @Published private(set) var lastSync: Date?
    @Published private(set) var hasLoadedOnce: Bool = false

    private let repository: TursoRepository
    private let provider: GameServerProvider
    private var pollTask: Task<Void, Never>?
    private var inFlight: Task<Bool, Never>?

    init() {
        let repo = TursoRepository()
        self.repository = repo
        self.provider = GameServerProvider(turso: repo)
        if let cached = provider.cached() {
            self.homeServer = cached
        }
    }

    /// Starts the auto-poll loop: 60s after success, 5s after failure.
    func start() {
        guard pollTask == nil else { return }
        pollTask = Task { [weak self] in
            await NotificationManager.shared.requestAuthorizationIfNeeded()
            while !Task.isCancelled {
                guard let self = self else { return }
                let ok = await self.refresh()
                let delay: UInt64 = ok ? 60_000_000_000 : 5_000_000_000
                try? await Task.sleep(nanoseconds: delay)
            }
        }
    }

    @discardableResult
    func refresh() async -> Bool {
        if let existing = inFlight {
            return await existing.value
        }
        // Unstructured task so pull-to-refresh cancellation does not abort the request.
        let task = Task { await self.load() }
        inFlight = task
        let result = await task.value
        inFlight = nil
        return result
    }

    private func load() async -> Bool {
        do {
            let server = try await provider.resolve()
            let response = try await repository.getPublicBossTimers(gameServer: server)
            homeServer = server
            targetServer = response.targetServer
            active = response.active
            inactiveCount = response.inactive.count
            status = .live
            errorMessage = nil
            lastSync = Date()
            hasLoadedOnce = true
            await NotificationManager.shared.reschedule(for: response.active)
            return true
        } catch {
            if error is CancellationError { return false }
            if let urlError = error as? URLError, urlError.code == .cancelled { return false }
            status = .reconnecting
            errorMessage = error.localizedDescription
            return false
        }
    }
}
