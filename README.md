# Codex Watch Ultra

An unofficial Apple Watch companion for checking Codex usage and receiving task-completion alerts from your wrist.

> Built for people who keep Codex running on a Mac and do not want to open the computer just to check quota or task status.

![Option 5 watch UI preview](ui/option5-preview.png)

## What It Does

- Shows Codex usage on Apple Watch:
  - 5-hour usage window
  - 7-day usage window
  - credits balance
  - latest task status
- Sends task-completion events from the Mac to the iPhone companion app.
- Lets iPhone notifications mirror to Apple Watch when Codex finishes a task.
- Runs through a local LAN relay; no iCloud or CloudKit dependency.

## Architecture

```text
Codex on Mac
  -> mac-helper/codex-rate-limits.mjs
  -> mac-helper/codex-watch-relay.mjs
  -> iPhone companion app
  -> Apple Watch app / mirrored notifications
```

Core pieces:

- `mac-helper/codex-rate-limits.mjs` reads Codex usage from the local Codex app server.
- `mac-helper/codex-stop-event.mjs` records task-completion events.
- `mac-helper/codex-watch-relay.mjs` serves `/snapshot`, `/events`, and `/health` on port `8765`.
- `Sources/Shared/CodexRelayClient.swift` reads the local relay from iOS and watchOS.
- `Sources/WatchApp/CodexUsageWatchView.swift` renders the Watch dashboard.

## Requirements

- macOS with Codex installed
- Xcode 26 or newer
- XcodeGen
- Node.js 20 or newer
- iPhone and Apple Watch for device installs
- Apple Developer Program membership for TestFlight or App Store distribution

For private development builds, iPhone and Apple Watch need Developer Mode enabled. TestFlight and App Store builds do not.

## Quick Start

```sh
git clone https://github.com/YOUR_USERNAME/codex-watch-ultra.git
cd codex-watch-ultra
cp .env.example .env.local
```

Edit `.env.local` with your device ids, signing identities, provisioning profiles, and relay URL.

Generate the Xcode project:

```sh
xcodegen generate
```

Start the local relay:

```sh
node mac-helper/codex-watch-relay.mjs
```

Check the relay:

```sh
curl http://127.0.0.1:8765/health
curl http://127.0.0.1:8765/snapshot | jq .
```

See [Setup](docs/setup.md) for device installation, Codex notification hooks, and TestFlight notes.

## Configuration

The repo intentionally does not include personal signing files, device ids, Apple account details, or local IP addresses.

Use `.env.local` for private values:

```sh
IPHONE_DEVICE_ID=
WATCH_DEVICE_ID=
IOS_SIGN_IDENTITY=
WATCH_SIGN_IDENTITY=
IOS_PROFILE=
WATCH_PROFILE=
CODEX_WATCH_RELAY_URL=http://your-mac.local:8765
```

Update `CodexWatchRelayURLs` in `project.yml` before building for real devices so the iPhone and Watch know how to reach your Mac relay.

## Distribution

Recommended path:

1. Local development install with Xcode.
2. TestFlight beta for friends and early users.
3. App Store submission after the setup flow, privacy copy, and error states are polished.

See [GitHub Release Checklist](docs/github-release-checklist.md) and [Privacy and Brand Notes](docs/privacy-and-brand.md).

## Roadmap

- First-run setup screen for relay URL.
- Bonjour discovery for the Mac relay.
- TestFlight-ready build configuration.
- More Watch layouts and complications.
- Better diagnostics for signing, local network permission, and relay reachability.

## Disclaimer

This is an unofficial companion app. It is not affiliated with, endorsed by, or sponsored by OpenAI or Apple. Codex, Apple Watch, iPhone, and related marks belong to their respective owners.

## License

MIT. See [LICENSE](LICENSE).
