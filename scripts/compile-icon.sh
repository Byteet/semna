#!/bin/zsh
# Compiles the layered Liquid Glass app icon Resources/Semna.icon (Icon Composer) into <app>/Contents/Resources/Assets.car.
#
#   scripts/compile-icon.sh build/Semna.app
#
# macOS 26 and later find the icon through CFBundleIconName = Semna (Resources/Info.plist) and draw it with the
# Liquid Glass treatment in the Default, Dark, Clear and Tinted icon styles. actool also stores flattened renders
# for older systems in the same Assets.car. Resources/AppIcon.icns (CFBundleIconFile) is copied by the caller and
# stays as the plain fallback; the loose Semna.icns actool writes is removed.
# The layer SVGs in Semna.icon/Assets come from scripts/make-icon.swift --layers (see docs/brand.md).
set -euo pipefail
cd "$(dirname "$0")/.."
APP=${1:?usage: scripts/compile-icon.sh <path to .app>}
MIN_OS=$(/usr/libexec/PlistBuddy -c "Print :LSMinimumSystemVersion" Resources/Info.plist)
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
mkdir -p "$APP/Contents/Resources"
rm -f "$APP/Contents/Resources/Assets.car"
xcrun actool Resources/Semna.icon --compile "$APP/Contents/Resources" \
  --app-icon Semna --platform macosx --target-device mac --minimum-deployment-target "$MIN_OS" \
  --standalone-icon-behavior none --output-partial-info-plist "$WORK/icon-info.plist" \
  --errors --warnings --output-format human-readable-text > "$WORK/actool.log"
# actool exits 0 even when it reports errors, so check its log and its output.
grep -E ": (error|warning):" "$WORK/actool.log" >&2 || true
if grep -q ": error:" "$WORK/actool.log"; then print -u2 "compile-icon: actool failed"; exit 1; fi
# actool still writes a loose Semna.icns for macOS. The bundle's CFBundleIconFile is AppIcon.icns, so drop it.
rm -f "$APP/Contents/Resources/Semna.icns"
[[ -s $APP/Contents/Resources/Assets.car ]] || { print -u2 "compile-icon: actool did not write Assets.car"; exit 1; }
ICON_NAME=$(/usr/libexec/PlistBuddy -c "Print :CFBundleIconName" "$WORK/icon-info.plist")
[[ $(/usr/libexec/PlistBuddy -c "Print :CFBundleIconName" Resources/Info.plist 2>/dev/null) == "$ICON_NAME" ]] ||
  { print -u2 "compile-icon: set CFBundleIconName to $ICON_NAME in Resources/Info.plist"; exit 1; }
