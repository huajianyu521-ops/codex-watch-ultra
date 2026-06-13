# Setup

This guide is for developers who want to run Codex Watch Ultra locally.

## 1. Install Tools

- Xcode 26 or newer
- XcodeGen
- Node.js 20 or newer
- `jq` for relay checks

Confirm Xcode is selected:

```sh
sudo xcode-select -s /Applications/Xcode.app/Contents/Developer
xcodebuild -version
```

## 2. Configure The Relay URL

Find your Mac hostname:

```sh
scutil --get LocalHostName
```

If it returns `My-Mac`, your relay URL is usually:

```text
http://My-Mac.local:8765
```

Update `CodexWatchRelayURLs` in `project.yml` before building iPhone and Watch apps.

## 3. Start The Mac Relay

```sh
node mac-helper/codex-watch-relay.mjs
```

Check:

```sh
curl http://127.0.0.1:8765/health
curl http://127.0.0.1:8765/snapshot | jq .
```

## 4. Build The Apps

```sh
xcodegen generate
open CodexWatchUltra.xcodeproj
```

In Xcode:

- Select your development team for iOS and watchOS targets.
- Build `CodexUsageiOS` to your iPhone.
- Build `CodexUsageWatch` to your Apple Watch.

For local development installs, keep Developer Mode enabled on both devices.

## 5. Enable Permissions

On iPhone:

- Allow notifications.
- Allow Local Network access.

On Apple Watch:

- Keep the watch unlocked during install.
- Open the app once after install.

## 6. Completion Alerts

Install the Codex notify hook from [Install Codex Completion Notification Hook](install-codex-hook.md).

## 7. TestFlight Path

For testers, use TestFlight instead of local development signing:

1. Join Apple Developer Program.
2. Create the app in App Store Connect.
3. Archive from Xcode.
4. Upload the build.
5. Add internal testers first.
6. Submit a beta build for external TestFlight review.
7. Share a public link after approval.
