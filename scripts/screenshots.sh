#!/bin/bash
# Take the pictures in docs/screenshots from a build with made-up devices.
# Needs a 2x display and Screen Recording permission for the terminal.
#   scripts/screenshots.sh [folder] [name…]
set -euo pipefail
cd "$(dirname "$0")/.."
if [ -d /Applications/Xcode.app/Contents/Developer ]; then
    export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
fi
OUT="${1:-docs/screenshots}"; shift || true
ONLY=" $* "
mkdir -p "$OUT"

swift build --scratch-path .build/sample -Xswiftc -DSAMPLE_DATA ${SWIFT_BUILD_FLAGS:-}
APP=build/sample/ViaBar.app
scripts/bundle.sh .build/sample/debug/ViaBar "$APP"
plutil -replace CFBundleIdentifier -string com.targettriangle.viabar.sample "$APP/Contents/Info.plist"
codesign --force --sign - "$APP"
defaults delete com.targettriangle.viabar.sample 2>/dev/null || true   # remembered window layout

# A config folder of its own, so nothing personal is read or shown.
export XDG_CONFIG_HOME="$PWD/build/sample/config"
rm -rf "$XDG_CONFIG_HOME" build/sample/empty
CONFIG="$XDG_CONFIG_HOME/viabar"
mkdir -p "$CONFIG/actions" "$CONFIG/keyboards/342d-e491-epomaker-split70/profiles"
action() { # file, name, command, hotkey, heading
    cat > "$CONFIG/actions/$1.json" <<JSON
{ "name": "$2", "run": { "shell": "$3" }, "hotkey": "ctrl+alt+shift+$4",
  "hud": { "enabled": true, "title": "$5", "source": "output" } }
JSON
}
action desk-lamp "Desk lamp" "~/bin/lamp.sh toggle" F13 Lamp
action mute-mic "Mute mic" "~/bin/mic.sh toggle" F16 Microphone
action next-display "Next display" "~/bin/display.sh next" F17 Display
for name in Writing Coding Travel; do
    echo "{ \"name\": \"$name\", \"layers\": [[0]], \"updatedAt\": \"2026-12-01T09:00:00Z\" }" \
        > "$CONFIG/keyboards/342d-e491-epomaker-split70/profiles/$name.json"
done

shot() { # name, sample, view, dark, wide
    if [ "$ONLY" != "  " ] && [[ "$ONLY" != *" $1 "* ]]; then return; fi
    local args=()
    [ "$3" = menu ] && args=(-hasLaunchedBefore YES) || args=(-hasLaunchedBefore NO)
    local config="$XDG_CONFIG_HOME"
    [[ "$2" = *empty ]] && config="$PWD/build/sample/empty"   # a Mac that never saw ViaBar
    XDG_CONFIG_HOME="$config" VIABAR_SAMPLE=$2 VIABAR_VIEW=$3 VIABAR_DARK=$4 VIABAR_WIDE=${5:-0} VIABAR_CAPTURE="$OUT/$1.png" \
        "$APP/Contents/MacOS/ViaBar" "${args[@]}" -ApplePersistenceIgnoreState YES 2> "build/sample/$1.log" \
        || { echo "$1 failed, see build/sample/$1.log"; exit 1; }
    echo "$OUT/$1.png"
}
if [ "$OUT" != docs/screenshots ]; then  # extra views, for checking by eye
    shot start empty keymap 0
    shot denied denied keymap 1
    shot start-denied denied-empty keymap 1
    shot settings devices settings 0
    shot profiles devices profiles 1
    shot pad-lighting devices padlight 0
    shot pad-profiles devices padprofiles 0
fi
shot main-window devices keymap 0
shot main-window-dark devices keymap 1
shot key-editor devices editor 0
shot lighting devices lighting 0
shot actions devices actions 0
shot macro-pad devices pad 0
shot menu-bar devices menu 0
shot wide devices editor 0 1
