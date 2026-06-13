#!/usr/bin/env bash
set -euo pipefail

echo "== Xcode apps =="
ls -ld /Applications/Xcode* 2>/dev/null || true

echo "== Active developer dir =="
xcode-select -p || true
xcodebuild -version 2>&1 || true

echo "== Install helpers =="
command -v mas || true
command -v xcodes || true
test -x "$HOME/.local/bin/xcodes" && "$HOME/.local/bin/xcodes" version || true
command -v aria2c || true

echo "== Space =="
df -h / /Applications /Users | sed -n '1,20p'

echo "== Known blockers from this machine =="
echo "- mas install 497799835 failed because sudo requires a password in non-interactive mode."
echo "- xcodes install 26.2 failed because Apple Developer username/password is missing."

