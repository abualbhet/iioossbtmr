# BossTimer (iOS)

SwiftUI port of the Android BossTimer app (without the floating overlay). iOS 16+, no third-party packages.

## Required environment variables

Set these in the shell / CI before running `xcodegen generate`. They are injected into Info.plist through build settings. No secrets are stored in the repo.

| Variable | Description |
|---|---|
| `TURSO_URL` | Turso database URL (`libsql://...` or `https://...`) |
| `TURSO_TOKEN` | Turso auth token |
| `GUILD_ID` | Guild id used to look up `game_server` in `bot_configs` |
| `GAME_SERVER` | Fallback server, used only when `GUILD_ID` is empty or the DB is unreachable and nothing is cached |

## Build

    export TURSO_URL=... TURSO_TOKEN=... GUILD_ID=... GAME_SERVER=...
    xcodegen generate
    xcodebuild -project BossTimer.xcodeproj -scheme BossTimer \
      -sdk iphonesimulator -destination 'generic/platform=iOS Simulator' build

## Behavior

- Auto-poll every 60s (retry in 5s on failure) plus pull-to-refresh.
- Local notification 5 minutes before each upcoming spawn.
