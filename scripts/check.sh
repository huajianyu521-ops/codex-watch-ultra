#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

echo "== Generate project =="
xcodegen generate

echo "== Swift typecheck: Shared + Mac =="
swiftc -typecheck \
  Sources/Shared/CodexUsageModels.swift \
  Sources/Shared/LocalSnapshotCache.swift \
  Sources/Shared/CodexRelayClient.swift \
  Sources/MacApp/*.swift

echo "== Swift typecheck: Shared + iOS =="
swiftc -typecheck \
  Sources/Shared/CodexUsageModels.swift \
  Sources/Shared/LocalSnapshotCache.swift \
  Sources/Shared/CodexRelayClient.swift \
  Sources/iOSApp/*.swift

echo "== Swift typecheck: Shared + Watch =="
swiftc -typecheck \
  Sources/Shared/CodexUsageModels.swift \
  Sources/Shared/LocalSnapshotCache.swift \
  Sources/Shared/CodexRelayClient.swift \
  Sources/WatchApp/*.swift

echo "== Plist lint =="
plutil -lint \
  Resources/MacApp/Info.plist \
  Resources/iOSApp/Info.plist \
  Resources/WatchApp/Info.plist \
  Resources/MacApp/CodexUsageMac.entitlements \
  Resources/iOSApp/CodexUsageiOS.entitlements \
  Resources/WatchApp/CodexUsageWatch.entitlements

echo "== Codex usage probe =="
node mac-helper/codex-rate-limits.mjs > tmp-latest-usage.json
node -e 'const s=require("./tmp-latest-usage.json"); console.log({codexPlan:s.codex.planType, primary:s.codex.primary, secondary:s.codex.secondary, credits:s.codex.credits?.balance})'

echo "== Relay script syntax =="
node --check mac-helper/codex-watch-relay.mjs

if [[ -d /Applications/Xcode.app ]]; then
  echo "== Xcode target builds =="
  DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer \
    xcodebuild -project CodexWatchUltra.xcodeproj -target CodexUsageiOS -configuration Debug -sdk iphoneos CODE_SIGNING_ALLOWED=NO build >/tmp/codex-watch-ios-build.log
  DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer \
    xcodebuild -project CodexWatchUltra.xcodeproj -target CodexUsageWatch -configuration Debug -sdk watchos CODE_SIGNING_ALLOWED=NO build >/tmp/codex-watch-watch-build.log
  DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer \
    xcodebuild -project CodexWatchUltra.xcodeproj -target CodexUsageMac -configuration Debug -sdk macosx CODE_SIGNING_ALLOWED=NO build >/tmp/codex-watch-mac-build.log
fi

echo "OK"
