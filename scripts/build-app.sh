#!/bin/zsh
# Builds build/Semna.app for local development: arm64 only, release or debug.
# Signed with the first Apple Development identity found, or SEMNA_SIGN_ID, so keychain access survives rebuilds.
# SEMNA_SIGN_ID=- signs ad-hoc. Hardened runtime stays off here. Public releases are built by scripts/release.sh.
#
# Token drivers: Semna finds the drivers users install from their token's manufacturer. For development, an
# optional, never committed folder Vendor/drivers can hold drivers, and when it exists they are copied into
# Contents/Frameworks. Vendor-signed ones keep their own signature, unsigned ones get the app's identity.
# Without that folder the app is built with no drivers, as public releases are.
set -e
cd "$(dirname "$0")/.."
CONFIG=${1:-release}
swift build -c "$CONFIG" --arch arm64 --product Semna
BIN=$(swift build -c "$CONFIG" --arch arm64 --show-bin-path)/Semna
APP=build/Semna.app
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/Semna"
cp Resources/Info.plist "$APP/Contents/Info.plist"
cp Resources/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
# Translations the system reads from the bundle (Shortcuts actions, Services menu), then the Shortcuts metadata.
cp -R Resources/Localization/*.lproj "$APP/Contents/Resources/"
scripts/appintents-metadata.sh "$CONFIG" "$APP"
IDENTITY=${SEMNA_SIGN_ID:-$(security find-identity -v -p codesigning | sed -n 's/.*) \([0-9A-F]\{40\}\) "Apple Development.*/\1/p' | head -1)}
if [ -z "$IDENTITY" ]; then
  echo "No Apple Development identity found, signing ad-hoc"
  IDENTITY=-
fi
DRIVERS=(Vendor/drivers/*.dylib(N))
if (( ${#DRIVERS} )); then
  mkdir -p "$APP/Contents/Frameworks"
  cp -p "${DRIVERS[@]}" "$APP/Contents/Frameworks/"
  for lib in "$APP"/Contents/Frameworks/*.dylib; do
    codesign -v "$lib" 2>/dev/null || codesign --force --sign "$IDENTITY" --timestamp=none "$lib"
  done
  echo "Bundled ${#DRIVERS} local development drivers from Vendor/drivers (never distribute this build)"
else
  echo "No Vendor/drivers folder: building without bundled drivers, Semna will use the installed ones"
fi
codesign --force --sign "$IDENTITY" --timestamp=none "$APP"
codesign --verify --strict "$APP"
echo "Built $APP ($(lipo -archs "$APP/Contents/MacOS/Semna"), $CONFIG)"
