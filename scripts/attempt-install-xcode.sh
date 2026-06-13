#!/usr/bin/env bash
set -euo pipefail

VERSION="${1:-26.2}"
XCODES="$HOME/.local/bin/xcodes"

if [ -d "/Applications/Xcode.app" ]; then
  echo "Xcode.app already exists."
  exit 0
fi

if [ -x "$XCODES" ]; then
  echo "Trying xcodes install $VERSION without superuser..."
  "$XCODES" install "$VERSION" \
    --directory /Applications \
    --no-superuser \
    --empty-trash \
    --aria2 "$(command -v aria2c || true)"
  exit $?
fi

if command -v mas >/dev/null 2>&1; then
  echo "Trying App Store install for Xcode..."
  mas install 497799835
  exit $?
fi

echo "No automatic installer is available. Install mas or xcodes first." >&2
exit 1

