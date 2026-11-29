#!/bin/zsh
# Records the SDK the app was really built against in its LC_BUILD_VERSION, before signing.
# usage: scripts/stamp-sdk-version.sh <Mach-O binary> (thin or universal)
#
# Why: swift build links through clang with --sysroot, and clang then writes the deployment target (15.0) as the
# SDK version instead of reading the SDK's SDKSettings.json. AppKit and SwiftUI read that version to decide which
# design an app gets: a binary that says "built with the macOS 15 SDK" keeps the old look on macOS 26 and later
# (no Liquid Glass toolbar, no glass controls), however new the SDK actually was.
set -e
BIN=$1
[ -f "$BIN" ] || { print -u2 "stamp-sdk-version: no binary at $BIN"; exit 1; }
SDK=$(xcrun --sdk macosx --show-sdk-version)
MINOS=$(vtool -show-build "$BIN" | awk '/minos/ { print $2; exit }')
[ -n "$MINOS" ] || { print -u2 "stamp-sdk-version: no LC_BUILD_VERSION in $BIN"; exit 1; }
vtool -set-build-version macos "$MINOS" "$SDK" -replace -output "$BIN.stamped" "$BIN" 2>/dev/null
chmod +x "$BIN.stamped"
mv "$BIN.stamped" "$BIN"
# Every architecture must now carry the real SDK.
vtool -show-build "$BIN" | awk -v sdk="$SDK" '/ sdk / && $2 != sdk { bad = 1 } END { exit bad }' ||
  { print -u2 "stamp-sdk-version: $BIN still reports another SDK"; exit 1; }
echo "Stamped $BIN:t: minos $MINOS, sdk $SDK"
