import SwiftUI
import UIKit

struct MainView: View {
    @EnvironmentObject private var store: BossTimerStore

    var body: some View {
        ZStack {
            Theme.backgroundGradient.ignoresSafeArea()

            VStack(spacing: 0) {
                HeaderView(
                    homeServer: store.homeServer,
                    targetServer: store.targetServer,
                    status: store.status,
                    lastSync: store.lastSync
                )

                ScrollView {
                    content
                        .padding(.horizontal, 16)
                        .padding(.top, 4)
                        .padding(.bottom, 24)
                }
                .refreshable {
                    await store.refresh()
                }
            }
        }
        .task {
            store.start()
        }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.didBecomeActiveNotification)) { _ in
            Task { await store.refresh() }
        }
    }

    @ViewBuilder
    private var content: some View {
        VStack(spacing: 14) {
            if let message = store.errorMessage {
                ErrorBanner(message: message)
            }

            if !store.hasLoadedOnce {
                LoadingState()
            } else if store.active.isEmpty {
                EmptyState()
            } else {
                TimelineView(.periodic(from: .now, by: 1)) { context in
                    let tours = OverlayFormatter.buildTours(
                        active: store.active,
                        homeServer: store.homeServer,
                        now: context.date
                    )
                    VStack(spacing: 14) {
                        ForEach(tours) { tour in
                            TourCardView(tour: tour, now: context.date)
                        }
                    }
                }
            }

            if store.hasLoadedOnce {
                Text("\(store.inactiveCount) inactive \u{00B7} auto-refresh every 60s \u{00B7} pull to refresh")
                    .font(.caption2)
                    .foregroundStyle(Theme.textSecondary.opacity(0.8))
                    .multilineTextAlignment(.center)
                    .padding(.top, 4)
            }
        }
    }
}

private struct ErrorBanner: View {
    let message: String

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(Theme.warning)
            Text(message)
                .font(.caption)
                .foregroundStyle(Theme.textPrimary)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Theme.warning.opacity(0.12))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Theme.warning.opacity(0.35), lineWidth: 1)
        )
    }
}

private struct LoadingState: View {
    var body: some View {
        VStack(spacing: 12) {
            ProgressView()
                .progressViewStyle(.circular)
                .tint(Theme.live)
            Text("Loading boss timers\u{2026}")
                .font(.subheadline)
                .foregroundStyle(Theme.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 60)
    }
}

private struct EmptyState: View {
    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: "moon.zzz.fill")
                .font(.system(size: 40))
                .foregroundStyle(Theme.textSecondary)
            Text("No active spawns")
                .font(.headline)
                .foregroundStyle(Theme.textPrimary)
            Text("Waiting for the next boss kill or event schedule.")
                .font(.caption)
                .foregroundStyle(Theme.textSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 60)
    }
}
