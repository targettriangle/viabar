#!/bin/bash
# Build dist/ViaBar-<version>.dmg: a universal ViaBar.app and an Applications shortcut.
# The version comes from Info.plist (CFBundleShortVersionString).
#
# Without settings the app gets an ad-hoc signature: fine for testing, but macOS
# blocks it on other Macs until the user allows it. For a public release set:
#
#   VIABAR_SIGN_IDENTITY   "Developer ID Application: … (TEAMID)" in the keychain
# and, to notarize, either
#   VIABAR_NOTARY_PROFILE  a profile saved with `xcrun notarytool store-credentials`
# or an App Store Connect API key:
#   VIABAR_NOTARY_KEY      path of the .p8 file
#   VIABAR_NOTARY_KEY_ID
#   VIABAR_NOTARY_ISSUER
#
# SWIFT_BUILD_FLAGS is passed to `swift build`, for example "-j 2" on a busy Mac.
set -euo pipefail
cd "$(dirname "$0")/.."

if [ -z "${DEVELOPER_DIR:-}" ] && [ -d /Applications/Xcode.app/Contents/Developer ]; then
    export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
fi

IDENTITY="${VIABAR_SIGN_IDENTITY:-}"
NOTARY=()
if [ -n "${VIABAR_NOTARY_PROFILE:-}" ]; then
    NOTARY=(--keychain-profile "$VIABAR_NOTARY_PROFILE")
elif [ -n "${VIABAR_NOTARY_KEY:-}" ]; then
    NOTARY=(--key "$VIABAR_NOTARY_KEY" --key-id "${VIABAR_NOTARY_KEY_ID:?}" --issuer "${VIABAR_NOTARY_ISSUER:?}")
fi
if [ ${#NOTARY[@]} -gt 0 ] && [ -z "$IDENTITY" ]; then
    echo "Notarization needs VIABAR_SIGN_IDENTITY." >&2; exit 1
fi

VERSION=$(plutil -extract CFBundleShortVersionString raw Info.plist)
if [ "$VERSION" != "$(plutil -extract CFBundleVersion raw Info.plist)" ]; then
    echo "The two versions in Info.plist differ." >&2; exit 1
fi
WORK=build/release
STAGE="$WORK/dmg"
APP="$STAGE/ViaBar.app"
DMG="dist/ViaBar-$VERSION.dmg"
rm -rf "$WORK"
mkdir -p "$STAGE" dist

# Both architectures at once, each in its own build folder, then joined.
echo "==> Building for arm64 and x86_64…"
PIDS=()
for ARCH in arm64 x86_64; do
    swift build -c release --triple "$ARCH-apple-macosx15.0" --scratch-path ".build/release-$ARCH" \
        ${SWIFT_BUILD_FLAGS:-} > "$WORK/build-$ARCH.log" 2>&1 &
    PIDS+=($!)
done
FAILED=0
for PID in "${PIDS[@]}"; do wait "$PID" || FAILED=1; done
if [ "$FAILED" = 1 ]; then tail -n 40 "$WORK"/build-*.log >&2; exit 1; fi
for ARCH in arm64 x86_64; do
    # The folder's name depends on the Swift version, so ask.
    BIN=$(swift build -c release --triple "$ARCH-apple-macosx15.0" --scratch-path ".build/release-$ARCH" --show-bin-path)
    cp "$BIN/ViaBar" "$WORK/ViaBar-$ARCH"
done
lipo -create "$WORK/ViaBar-arm64" "$WORK/ViaBar-x86_64" -output "$WORK/ViaBar"
strip -Sx "$WORK/ViaBar"   # drops debug paths of the machine that built it
scripts/bundle.sh "$WORK/ViaBar" "$APP"

if [ -n "$IDENTITY" ]; then
    echo "==> Signing with Developer ID…"
    codesign --force --options runtime --timestamp --sign "$IDENTITY" "$APP"
else
    echo "==> No VIABAR_SIGN_IDENTITY: signing ad hoc (do not publish this build)"
    codesign --force --options runtime --sign - "$APP"
fi
codesign --verify --strict --deep "$APP"

if [ ${#NOTARY[@]} -gt 0 ]; then
    echo "==> Notarizing the app…"
    ditto -c -k --keepParent "$APP" "$WORK/ViaBar.zip"
    xcrun notarytool submit "$WORK/ViaBar.zip" "${NOTARY[@]}" --wait
    xcrun stapler staple "$APP"
fi

echo "==> Making $DMG…"
ln -s /Applications "$STAGE/Applications"
hdiutil create -volname "ViaBar $VERSION" -srcfolder "$STAGE" -fs HFS+ -format UDZO -ov -quiet "$DMG"
if [ -n "$IDENTITY" ]; then
    codesign --force --timestamp --sign "$IDENTITY" "$DMG"
fi
if [ ${#NOTARY[@]} -gt 0 ]; then
    xcrun notarytool submit "$DMG" "${NOTARY[@]}" --wait
    xcrun stapler staple "$DMG"
    spctl --assess --type open --context context:primary-signature --verbose "$DMG"
elif [ -n "$IDENTITY" ]; then
    echo "==> Signed but not notarized: macOS still blocks it. See the notary settings above."
fi
hdiutil verify -quiet "$DMG"
echo "==> $DMG ($(lipo -archs "$APP/Contents/MacOS/ViaBar"))"
shasum -a 256 "$DMG"
