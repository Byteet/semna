#!/bin/zsh
# Writes Contents/Resources/Metadata.appintents into a built Semna.app. Shortcuts, Spotlight and Siri only list an
# app's actions when the bundle carries this metadata, because the system reads it without running the app.
#
# Xcode makes it in its "Extract App Intents Metadata" build step. `swift build` has no such step, so this runs the
# same Xcode tool, appintentsmetadataprocessor, on what the Swift Build backend of `swift build` already leaves behind:
# the module's source list and the compile-time values the compiler emits for App Intents types (.swiftconstvalues).
# Swift Build is SwiftPM's default backend in Xcode 26 and later. With the older native backend there are no
# .swiftconstvalues files and this script stops with an explanation.
#
# Usage: scripts/appintents-metadata.sh [release|debug] [path/to/Semna.app]
set -e
cd "$(dirname "$0")/.."
CONFIG=${1:-release}
APP=${2:-build/Semna.app}
MODULE=Semna
case $CONFIG in
  release) DIR=Release ;;
  debug) DIR=Debug ;;
  *) echo "error: unknown configuration $CONFIG" >&2; exit 1 ;;
esac

OBJ=.build/out/Intermediates.noindex/$MODULE.build/$DIR/$MODULE-p.build/Objects-normal
# Every architecture sees the same declarations, so one is enough. arm64 when it was built.
ARCH=arm64
[ -d "$OBJ/$ARCH" ] || ARCH=$(/bin/ls "$OBJ" 2>/dev/null | head -1)
OBJ=$OBJ/$ARCH
SOURCES=$OBJ/$MODULE.SwiftFileList
if [ -z "$ARCH" ] || [ ! -f "$SOURCES" ]; then
  echo "error: no Swift Build output for $MODULE ($CONFIG). App Intents metadata needs SwiftPM's Swift Build backend:" >&2
  echo "       swift build -c $CONFIG --build-system swiftbuild --product $MODULE" >&2
  exit 1
fi

# A whole-module (release) build leaves one file for the module, an incremental (debug) build one per source file.
# Only files belonging to a current source are taken, so a deleted intent can never come back from a stale file.
# Run this right after `swift build`: the compiler leaves a values file untouched when its contents did not change,
# so file dates cannot tell a stale file from a current one.
WORK=.build/appintents/$DIR
mkdir -p "$WORK"
LIST=$WORK/const-values.txt
: > "$LIST"
if [ "$CONFIG" = release ]; then
  VALUES=$OBJ/$MODULE-primary.swiftconstvalues
  [ -f "$VALUES" ] || { echo "error: $VALUES missing" >&2; exit 1; }
  echo "${VALUES:A}" >> "$LIST"
else
  while IFS= read -r src; do
    VALUES=$OBJ/${src:t:r}.swiftconstvalues
    [ -f "$VALUES" ] && echo "${VALUES:A}" >> "$LIST"
  done < "$SOURCES"
fi

PLIST=Resources/Info.plist
TARGET=$(plutil -extract LSMinimumSystemVersion raw "$PLIST")
BUNDLE_ID=$(plutil -extract CFBundleIdentifier raw "$PLIST")
SDK=$(xcrun --sdk macosx --show-sdk-path)
TOOLCHAIN=${$(xcrun --find swift):h:h:h}
XCODE_BUILD=$(xcodebuild -version | awk '/Build version/ { print $3 }')
# Phrases are translated in AppShortcuts.strings. Without such files the tool is told not to look for them.
LOCALIZED=(Resources/Localization/*.lproj/AppShortcuts.strings(N))
FLAGS=()
(( ${#LOCALIZED} )) || FLAGS+=(--no-app-shortcuts-localization)

rm -rf "$APP/Contents/Resources/Metadata.appintents"
xcrun appintentsmetadataprocessor \
  --output "$APP/Contents/Resources" \
  --toolchain-dir "$TOOLCHAIN" \
  --module-name "$MODULE" \
  --sdk-root "$SDK" \
  --xcode-version "$XCODE_BUILD" \
  --platform-family macOS \
  --deployment-target "$TARGET" \
  --target-triple "$ARCH-apple-macos$TARGET" \
  --bundle-identifier "$BUNDLE_ID" \
  --binary-file "$APP/Contents/MacOS/$MODULE" \
  --source-file-list "$SOURCES" \
  --swift-const-vals-list "$LIST" \
  --compile-time-extraction \
  --deployment-aware-processing \
  --force \
  "${FLAGS[@]}" 2>&1 | grep -v -E "^[0-9-]+ [0-9:.]+ appintentsmetadataprocessor\[[0-9:]+\] (Starting|Writing|Metadata root|Extracted)" || true

ACTIONS=$APP/Contents/Resources/Metadata.appintents/extract.actionsdata
[ -f "$ACTIONS" ] || { echo "error: no App Intents metadata was written" >&2; exit 1; }
FOUND=$(python3 -c 'import json, sys; d = json.load(open(sys.argv[1])); print(len(d["actions"]), len(d["autoShortcuts"]))' "$ACTIONS")
echo "App Intents metadata: ${FOUND% *} actions, ${FOUND#* } App Shortcuts"
[ "${FOUND% *}" != 0 ] || { echo "error: the metadata lists no actions" >&2; exit 1; }

# Checks every phrase has a translation and each translation keeps the app name, as Xcode does after extraction.
for strings in "${LOCALIZED[@]}"; do
  if ! REPORT=$(xcrun appshortcutstringsprocessor --input-data-path "$APP/Contents/Resources/Metadata.appintents" \
      --platform-family macOS --deployment-target "$TARGET" --source-file "${strings:A}" 2>&1) ||
     [[ $REPORT == *'"status" : "error"'* ]]; then
    print -r -- "$REPORT" >&2
    echo "error: App Shortcut phrases in $strings do not match the code" >&2
    exit 1
  fi
done
echo "App Shortcut phrases checked: ${#LOCALIZED} languages"
