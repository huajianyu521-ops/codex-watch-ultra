#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"

if [[ -f .env.local ]]; then
  set -a
  # shellcheck disable=SC1091
  source .env.local
  set +a
fi

IPHONE_DEVICE_ID="${IPHONE_DEVICE_ID:?Set IPHONE_DEVICE_ID in .env.local}"
WATCH_DEVICE_ID="${WATCH_DEVICE_ID:?Set WATCH_DEVICE_ID in .env.local}"
IOS_BUNDLE_ID="${IOS_BUNDLE_ID:-com.huamacmini.CodexWatchUltra.ios}"
WATCH_BUNDLE_ID="${WATCH_BUNDLE_ID:-com.huamacmini.CodexWatchUltra.watch}"

IOS_SIGN_IDENTITY="${IOS_SIGN_IDENTITY:?Set IOS_SIGN_IDENTITY in .env.local}"
WATCH_SIGN_IDENTITY="${WATCH_SIGN_IDENTITY:?Set WATCH_SIGN_IDENTITY in .env.local}"
IOS_PROFILE="${IOS_PROFILE:?Set IOS_PROFILE in .env.local}"
WATCH_PROFILE="${WATCH_PROFILE:?Set WATCH_PROFILE in .env.local}"

IOS_SYMROOT="${IOS_SYMROOT:-/tmp/codex-watch-products-ios-diagnostics}"
IOS_OBJROOT="${IOS_OBJROOT:-/tmp/codex-watch-obj-ios-diagnostics}"
WATCH_SYMROOT="${WATCH_SYMROOT:-/tmp/codex-watch-products-watch-layout}"
WATCH_OBJROOT="${WATCH_OBJROOT:-/tmp/codex-watch-obj-watch-layout}"
IOS_APP="$IOS_SYMROOT/Debug-iphoneos/CodexUsageiOS.app"
WATCH_APP="$WATCH_SYMROOT/Debug-watchos/CodexUsageWatch.app"

mkdir -p build/logs

require_file() {
  local file="$1"
  if [[ ! -f "$file" ]]; then
    echo "Missing required file: $file" >&2
    exit 10
  fi
}

sign_app() {
  local app="$1"
  local profile="$2"
  local identity="$3"
  local label="$4"
  local profile_plist="/tmp/codex-watch-$label-profile.plist"
  local entitlements="/tmp/codex-watch-$label-entitlements.plist"

  require_file "$profile"
  test -d "$app"

  cp "$profile" "$app/embedded.mobileprovision"
  security cms -D -i "$profile" > "$profile_plist"
  /usr/libexec/PlistBuddy -x -c 'Print :Entitlements' "$profile_plist" > "$entitlements"

  for binary in "$app/__preview.dylib" "$app"/*.debug.dylib; do
    if [[ -e "$binary" ]]; then
      /usr/bin/codesign --force --sign "$identity" --timestamp=none --generate-entitlement-der "$binary"
    fi
  done

  /usr/bin/codesign --force --sign "$identity" --timestamp=none \
    --entitlements "$entitlements" --generate-entitlement-der "$app"
  /usr/bin/codesign --verify --deep --strict --verbose=4 "$app"
}

echo "== Relay snapshot =="
curl -sS --max-time 10 http://127.0.0.1:8765/snapshot \
  | jq '{planLabel,codexPlanType,primaryRemaining:.primary.remainingPercent,secondaryRemaining:.secondary.remainingPercent,latestTaskStatus}'

echo "== Generate Xcode project =="
xcodegen generate

echo "== Build unsigned iPhone app =="
rm -rf "$IOS_SYMROOT" "$IOS_OBJROOT"
xcrun xcodebuild -project CodexWatchUltra.xcodeproj -scheme CodexUsageiOS \
  -configuration Debug -destination 'generic/platform=iOS' \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY='' \
  SYMROOT="$IOS_SYMROOT" OBJROOT="$IOS_OBJROOT" \
  build > build/logs/ios-build-install-script.log 2>&1

echo "== Sign iPhone app =="
sign_app "$IOS_APP" "$IOS_PROFILE" "$IOS_SIGN_IDENTITY" ios

echo "== Build unsigned Watch app =="
rm -rf "$WATCH_SYMROOT" "$WATCH_OBJROOT"
xcrun xcodebuild -project CodexWatchUltra.xcodeproj -scheme CodexUsageWatch \
  -configuration Debug -destination 'generic/platform=watchOS' \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY='' \
  SYMROOT="$WATCH_SYMROOT" OBJROOT="$WATCH_OBJROOT" \
  build > build/logs/watch-build-install-script.log 2>&1

echo "== Sign Watch app =="
sign_app "$WATCH_APP" "$WATCH_PROFILE" "$WATCH_SIGN_IDENTITY" watch

echo "== iPhone DDI status =="
if ! xcrun devicectl device info ddiServices --device "$IPHONE_DEVICE_ID" > build/logs/iphone-ddi.log 2>&1; then
  cat build/logs/iphone-ddi.log
  echo "iPhone is not ready for developer install. Unlock it, keep Developer Mode on, and trust this Mac." >&2
  exit 20
fi
cat build/logs/iphone-ddi.log

echo "== Install iPhone app =="
xcrun devicectl device install app --device "$IPHONE_DEVICE_ID" "$IOS_APP" \
  | tee build/logs/ios-install.log

echo "== Launch iPhone app =="
xcrun devicectl device process launch --terminate-existing --device "$IPHONE_DEVICE_ID" "$IOS_BUNDLE_ID" \
  | tee build/logs/ios-launch.log

echo "== Install Watch app =="
xcrun devicectl device install app --device "$WATCH_DEVICE_ID" "$WATCH_APP" \
  | tee build/logs/watch-install.log

echo "== Launch Watch app =="
xcrun devicectl device process launch --terminate-existing --device "$WATCH_DEVICE_ID" "$WATCH_BUNDLE_ID" \
  | tee build/logs/watch-launch.log

echo "OK"
