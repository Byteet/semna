#!/bin/zsh
# Builds a public release of Semna: build/release/Semna-<version>.dmg, signed with a Developer ID, notarized
# by Apple and stapled, so it opens without warnings on any Mac (Apple Silicon or Intel) running macOS 15 or later.
#
#   ./scripts/release.sh
#
# Settings, all optional:
#   SEMNA_SIGN_ID          signing identity (name or SHA-1). Default: the first "Developer ID Application" one.
#   SEMNA_NOTARY_PROFILE   notarytool keychain profile. Default: semna-notary.
#
# One-time setup on the release Mac:
#   1. Developer ID Application certificate: the team's Account Holder creates it in
#      Xcode > Settings > Accounts > (team) > Manage Certificates > + > Developer ID Application.
#   2. Notary credentials in the login keychain, under the profile name semna-notary. Either option works:
#      a. App Store Connect API key (Users and Access > Integrations > Team Keys, role Developer or higher):
#           xcrun notarytool store-credentials semna-notary --key AuthKey_<KEYID>.p8 --key-id <key-id> --issuer <issuer-id>
#      b. Apple ID with an app-specific password from https://account.apple.com (Sign-In and Security):
#           xcrun notarytool store-credentials semna-notary --apple-id <apple-id> --team-id <team-id>
#      Nothing secret lives in this repository. Keep the .p8 file out of it (*.p8 is ignored anyway).
#
# What goes in, and what does not:
#   - Universal (arm64 + x86_64) release build of the app, Info.plist (version comes from CFBundleShortVersionString)
#     and icon. x86_64 matters beyond Intel Macs' own sake: the only known ACS ACOS5 driver is x86_64 only.
#   - The login item Contents/Library/LoginItems/SemnaLauncher.app (also universal), which opens Semna when a token
#     is plugged in. It only runs when the user turns that setting on. Signed first, with hardened runtime and no
#     entitlements, then the app around it (inside-out signing, no --deep).
#   - NO token drivers. Vendor drivers are proprietary and are never bundled in a public build. Users install
#     them from their token's maker or STISC, and Semna finds them (see docs/drivers.json).
#
# Hardened runtime is on, with only the entitlements in Resources/Semna.entitlements:
#   - com.apple.security.cs.disable-library-validation: Semna loads the PKCS#11 driver of the user's token
#     into its own process. Those libraries are signed by their makers (Thales, bit4id, Feitian, ACS), not by
#     Semna's team, and library validation would refuse them. This is the one exception the app needs.
#     Semna adds its own rule on top: drivers found automatically are only loaded from places the user's
#     account cannot change (see Sources/SemnaCore/DriverLocator.swift).
# Deliberately not requested:
#   - Network server or client entitlements: those only exist for sandboxed apps. Semna is not sandboxed,
#     because it must load drivers from system folders, and its website bridge listens on 127.0.0.1 only.
#   - allow-jit, allow-unsigned-executable-memory, allow-dyld-environment-variables, disable-executable-page-
#     protection: nothing in Semna or the drivers it was tested with needs them.
#   - Apple Events, camera, microphone and other privacy entitlements: not used.
set -euo pipefail
cd "$(dirname "$0")/.."

fail() { print -u2 -- "\nrelease: $1"; exit 1; }

PROFILE=${SEMNA_NOTARY_PROFILE:-semna-notary}
VERSION=$(/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" Resources/Info.plist)
BUILD_NUMBER=$(/usr/libexec/PlistBuddy -c "Print :CFBundleVersion" Resources/Info.plist)
OUT=build/release
APP=$OUT/Semna.app
DMG=$OUT/Semna-$VERSION.dmg
ENTITLEMENTS=Resources/Semna.entitlements

xcrun --find notarytool >/dev/null 2>&1 || fail "notarytool not found. Install Xcode 26 or later and run: sudo xcode-select -s /Applications/Xcode.app"

# 1. Signing identity. Only a Developer ID Application certificate can be notarized for distribution.
IDENTITY=${SEMNA_SIGN_ID:-$(security find-identity -v -p codesigning | sed -n 's/.*) \([0-9A-F]\{40\}\) "Developer ID Application.*/\1/p' | head -1)}
if [[ -z $IDENTITY ]]; then
  fail "no \"Developer ID Application\" signing identity in the keychain.
  Create one: Xcode > Settings > Accounts > select the team > Manage Certificates > + > Developer ID Application.
  (Needs the Account Holder or Admin role in a paid Apple Developer Program team.)
  Identities found now:
$(security find-identity -v -p codesigning | sed 's/^/    /')"
fi
security find-identity -v -p codesigning | grep -q "$IDENTITY" || fail "signing identity '$IDENTITY' not found or not valid"
security find-identity -v -p codesigning | grep "$IDENTITY" | grep -q "Developer ID Application" ||
  fail "'$IDENTITY' is not a Developer ID Application identity. Apple only notarizes apps signed with one."

# 2. Notary credentials, checked before the build so a missing profile fails fast.
if ! xcrun notarytool history --keychain-profile "$PROFILE" >/dev/null 2>&1; then
  fail "notary profile '$PROFILE' is missing or cannot sign in. Store credentials once, with either:
    an App Store Connect API key (Users and Access > Integrations > Team Keys):
      xcrun notarytool store-credentials $PROFILE --key AuthKey_<KEYID>.p8 --key-id <key-id> --issuer <issuer-id>
    or an Apple ID with an app-specific password (https://account.apple.com > Sign-In and Security):
      xcrun notarytool store-credentials $PROFILE --apple-id <your Apple ID> --team-id <your team ID>
  (Or set SEMNA_NOTARY_PROFILE to another profile name.)"
fi

echo "== Semna $VERSION ($BUILD_NUMBER), signing with $IDENTITY"

# 3. Build, universal. The prefix map keeps this Mac's folder names out of the binaries.
ARCH_FLAGS=(--arch arm64 --arch x86_64)
for product in Semna SemnaLauncher; do
  swift build -c release "${ARCH_FLAGS[@]}" --product $product -Xswiftc -file-prefix-map -Xswiftc "$PWD=."
done
BINDIR=$(swift build -c release "${ARCH_FLAGS[@]}" --show-bin-path)
for BIN in "$BINDIR/Semna" "$BINDIR/SemnaLauncher"; do
  ARCHS=$(lipo -archs "$BIN")
  [[ " $ARCHS " == *" arm64 "* && " $ARCHS " == *" x86_64 "* ]] || fail "expected a universal (arm64 + x86_64) $BIN:t, got $ARCHS"
  if strings -a "$BIN" | grep -q "/Users/"; then
    print -u2 "warning: $BIN:t still contains a /Users/ path:"
    strings -a "$BIN" | grep "/Users/" | head -5 >&2
  fi
done

rm -rf "$OUT"
HELPER=$APP/Contents/Library/LoginItems/SemnaLauncher.app
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" "$HELPER/Contents/MacOS"
cp "$BINDIR/Semna" "$APP/Contents/MacOS/Semna"
scripts/stamp-sdk-version.sh "$APP/Contents/MacOS/Semna"   # else macOS shows the pre-26 design, see the script
cp Resources/Info.plist "$APP/Contents/Info.plist"
cp Resources/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
scripts/compile-icon.sh "$APP" || fail "could not compile the Liquid Glass icon Resources/Semna.icon into Assets.car"
cp "$BINDIR/SemnaLauncher" "$HELPER/Contents/MacOS/SemnaLauncher"
cp Sources/SemnaLauncher/Info.plist "$HELPER/Contents/Info.plist"
for key in CFBundleShortVersionString CFBundleVersion; do
  /usr/libexec/PlistBuddy -c "Set :$key $(/usr/libexec/PlistBuddy -c "Print :$key" Resources/Info.plist)" "$HELPER/Contents/Info.plist"
done
cp -R Resources/Localization/*.lproj "$APP/Contents/Resources/"
scripts/appintents-metadata.sh release "$APP" || fail "could not write the Shortcuts (App Intents) metadata"

# Never ship vendor drivers, whatever is in Vendor/ on this Mac.
if [[ -n $(find "$APP" -name "*.dylib" -o -name "*.so" -o -name "*.framework") ]]; then
  fail "the bundle contains libraries, and public builds must not carry vendor drivers"
fi

# 4. Sign inside out: the helper (hardened runtime, no entitlements), then the app (hardened runtime, secure
#    timestamp, the entitlements above).
codesign --force --options runtime --timestamp --sign "$IDENTITY" "$HELPER"
codesign --verify --strict --verbose=2 "$HELPER"
codesign --display --verbose=2 "$HELPER" 2>&1 | grep -q "flags=.*runtime" || fail "hardened runtime is not on for the login item"
codesign --force --options runtime --timestamp --entitlements "$ENTITLEMENTS" --sign "$IDENTITY" "$APP"
codesign --verify --strict --deep --verbose=2 "$APP"
codesign --display --entitlements - --xml "$APP" 2>/dev/null | grep -q disable-library-validation ||
  fail "entitlements missing from the signed app"
codesign --display --verbose=2 "$APP" 2>&1 | grep -q "flags=.*runtime" || fail "hardened runtime is not on"

# 5. Disk image with the app and a link to /Applications.
STAGE=$(mktemp -d)
trap 'rm -rf "$STAGE"' EXIT
ditto "$APP" "$STAGE/Semna.app"
ln -s /Applications "$STAGE/Applications"
hdiutil create -volname "Semna $VERSION" -srcfolder "$STAGE" -fs HFS+ -format UDZO -imagekey zlib-level=9 -ov "$DMG" >/dev/null
codesign --force --timestamp --sign "$IDENTITY" "$DMG"
codesign --verify --verbose=2 "$DMG"

# 6. Notarize, then staple the ticket so the DMG also verifies offline.
echo "== notarizing (this usually takes a few minutes)"
RESULT=$(xcrun notarytool submit "$DMG" --keychain-profile "$PROFILE" --wait 2>&1) || true
print -r -- "$RESULT"
if ! print -r -- "$RESULT" | grep -q "status: Accepted"; then
  SUBMISSION=$(print -r -- "$RESULT" | sed -n 's/^ *id: \([0-9a-f-]\{36\}\).*/\1/p' | head -1)
  [[ -n $SUBMISSION ]] && xcrun notarytool log "$SUBMISSION" --keychain-profile "$PROFILE" || true
  fail "notarization was not accepted, see the log above"
fi
xcrun stapler staple "$DMG"
xcrun stapler validate "$DMG"

# 7. Check it the way Gatekeeper will, on the image and on the app inside it.
spctl --assess --type open --context context:primary-signature --verbose=2 "$DMG"
MOUNT=$(mktemp -d)
hdiutil attach "$DMG" -nobrowse -readonly -mountpoint "$MOUNT" >/dev/null
spctl --assess --type execute --verbose=2 "$MOUNT/Semna.app" || { hdiutil detach "$MOUNT" -quiet; fail "Gatekeeper rejected the app inside the DMG"; }
hdiutil detach "$MOUNT" -quiet

echo "\n== done: $DMG"
echo "SHA-256: $(shasum -a 256 "$DMG" | cut -d' ' -f1)"
