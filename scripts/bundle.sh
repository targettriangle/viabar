#!/bin/bash
# Put a built binary into an app bundle (unsigned): bundle.sh <binary> <ViaBar.app>
set -euo pipefail
cd "$(dirname "$0")/.."
BIN="$1"; APP="$2"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/ViaBar"
cp Info.plist "$APP/Contents/Info.plist"
cp Resources/Epomaker_Split70.json Resources/AppIcon.icns "$APP/Contents/Resources/"
