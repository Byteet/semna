#!/bin/zsh
# Packages the semna command-line tool (CLI and MCP server) for distribution:
#   build/cli/semna-<version>-macos.tar.gz   for Homebrew (packaging/homebrew/semna.rb) and manual installs
#   build/cli/semna-<version>-macos.zip      the archive sent to Apple's notary service
# Both hold the same universal (arm64 + x86_64) binary, installed as `semna`, plus LICENSE and the docs.
#
#   ./scripts/package-cli.sh                       Developer ID signature, hardened runtime, notarized
#   ./scripts/package-cli.sh --identity <id>       same, with this signing identity (name or SHA-1)
#   ./scripts/package-cli.sh --unsigned            local test build: ad-hoc signature, no notarization
#
# Settings, as in scripts/release.sh (the --identity flag wins over the variable):
#   SEMNA_SIGN_ID          signing identity. Default: the first "Developer ID Application" one.
#   SEMNA_NOTARY_PROFILE   notarytool keychain profile. Default: semna-notary. See release.sh for the setup.
#
# Notes:
#   - A bare command-line binary cannot be stapled (stapler only handles apps, packages and disk images).
#     The notarization ticket is still recorded with Apple, and Gatekeeper finds it online the first time the
#     binary runs from a quarantined download. Homebrew does not quarantine what it installs.
#   - Hardened runtime with com.apple.security.cs.disable-library-validation (Resources/Semna.entitlements),
#     for the same reason as the app: semna loads the token maker's PKCS#11 driver, which is signed by that
#     maker and not by Semna's team.
#   - No token drivers are ever packaged.
set -euo pipefail
cd "$(dirname "$0")/.."

fail() { print -u2 -- "\npackage-cli: $1"; exit 1; }

UNSIGNED=0
IDENTITY=${SEMNA_SIGN_ID:-}
PROFILE=${SEMNA_NOTARY_PROFILE:-semna-notary}
while (( $# )); do
  case $1 in
    --unsigned) UNSIGNED=1 ;;
    --identity) (( $# >= 2 )) || fail "--identity needs a value"; IDENTITY=$2; shift ;;
    --identity=*) IDENTITY=${1#--identity=} ;;
    -h|--help) sed -n '2,24p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) fail "unknown option $1 (see --help)" ;;
  esac
  shift
done

VERSION=$(/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" Resources/Info.plist)
ENTITLEMENTS=Resources/Semna.entitlements
OUT=build/cli
NAME=semna-$VERSION-macos
STAGE=$OUT/$NAME
TARBALL=$OUT/$NAME.tar.gz
ZIP=$OUT/$NAME.zip

# 1. Signing identity and notary profile, checked before the build so problems fail fast.
if (( ! UNSIGNED )); then
  xcrun --find notarytool >/dev/null 2>&1 || fail "notarytool not found. Install Xcode and run: sudo xcode-select -s /Applications/Xcode.app"
  if [[ -z $IDENTITY ]]; then
    IDENTITY=$(security find-identity -v -p codesigning | sed -n 's/.*) \([0-9A-F]\{40\}\) "Developer ID Application.*/\1/p' | head -1)
  fi
  [[ -n $IDENTITY ]] || fail "no \"Developer ID Application\" signing identity found. Pass --identity, set SEMNA_SIGN_ID,
  or run with --unsigned for a local test build. Identities found now:
$(security find-identity -v -p codesigning | sed 's/^/    /')"
  security find-identity -v -p codesigning | grep -F -- "$IDENTITY" | grep -q "Developer ID Application" ||
    fail "'$IDENTITY' is not a valid Developer ID Application identity. Apple only notarizes binaries signed with one."
  xcrun notarytool history --keychain-profile "$PROFILE" >/dev/null 2>&1 ||
    fail "notary profile '$PROFILE' is missing or cannot sign in. Set it up as described in scripts/release.sh."
  echo "== semna $VERSION, signing with $IDENTITY"
else
  echo "== semna $VERSION, UNSIGNED local build (ad-hoc signature, not notarized; do not distribute)"
fi

# 2. Universal release build. The prefix map keeps this Mac's folder names out of the binary.
BUILD_FLAGS=(-c release --arch arm64 --arch x86_64 --product semna-cli -Xswiftc -file-prefix-map -Xswiftc "$PWD=.")
swift build "${BUILD_FLAGS[@]}"
BIN=$(swift build "${BUILD_FLAGS[@]}" --show-bin-path)/semna-cli
[[ -f $BIN ]] || fail "build output not found at $BIN"
ARCHS=$(lipo -archs "$BIN")
[[ $ARCHS == *arm64* && $ARCHS == *x86_64* ]] || fail "expected a universal binary, got: $ARCHS"
if strings -a "$BIN" | grep -q "/Users/"; then
  print -u2 "warning: the binary still contains a /Users/ path:"
  strings -a "$BIN" | grep "/Users/" | head -5 >&2
fi

# 3. Stage: the binary as `semna`, with the license and docs.
rm -rf "$STAGE" "$TARBALL" "$ZIP"
mkdir -p "$STAGE/docs"
cp "$BIN" "$STAGE/semna"
cp LICENSE "$STAGE/LICENSE"
cp docs/cli.md docs/mcp.md "$STAGE/docs/"
BUILT_VERSION=$("$STAGE/semna" --version)
[[ $BUILT_VERSION == "semna $VERSION" ]] || fail "the binary reports '$BUILT_VERSION' but Info.plist says $VERSION (update SemnaVersion in Sources/SemnaCLIKit/CLI.swift)"
if [[ -n $(find "$STAGE" -name "*.dylib" -o -name "*.so" -o -name "*.framework") ]]; then
  fail "the package contains libraries, and public builds must not carry vendor drivers"
fi

# 4. Sign.
if (( UNSIGNED )); then
  codesign --force --sign - --identifier app.semna.cli "$STAGE/semna"
else
  codesign --force --options runtime --timestamp --entitlements "$ENTITLEMENTS" --identifier app.semna.cli --sign "$IDENTITY" "$STAGE/semna"
  codesign --display --verbose=2 "$STAGE/semna" 2>&1 | grep -q "flags=.*runtime" || fail "hardened runtime is not on"
  codesign --display --entitlements - --xml "$STAGE/semna" 2>/dev/null | grep -q disable-library-validation ||
    fail "entitlements missing from the signed binary"
fi
codesign --verify --strict --verbose=2 "$STAGE/semna"

# 5. Archives. ditto keeps permissions and the signature intact.
ditto -c -k --keepParent "$STAGE" "$ZIP"
tar -C "$OUT" -czf "$TARBALL" "$NAME"

# 6. Notarize the zip. The ticket covers the binary itself, so the tarball's identical copy is covered too.
if (( ! UNSIGNED )); then
  echo "== notarizing (this usually takes a few minutes)"
  RESULT=$(xcrun notarytool submit "$ZIP" --keychain-profile "$PROFILE" --wait 2>&1) || true
  print -r -- "$RESULT"
  if ! print -r -- "$RESULT" | grep -q "status: Accepted"; then
    SUBMISSION=$(print -r -- "$RESULT" | sed -n 's/^ *id: \([0-9a-f-]\{36\}\).*/\1/p' | head -1)
    [[ -n $SUBMISSION ]] && xcrun notarytool log "$SUBMISSION" --keychain-profile "$PROFILE" || true
    fail "notarization was not accepted, see the log above"
  fi
  echo "note: a bare binary cannot be stapled; Gatekeeper looks the ticket up online on first run."
fi

echo "\n== done ($ARCHS)"
echo "$TARBALL"
echo "  SHA-256: $(shasum -a 256 "$TARBALL" | cut -d' ' -f1)"
echo "$ZIP"
echo "  SHA-256: $(shasum -a 256 "$ZIP" | cut -d' ' -f1)"
(( UNSIGNED )) && echo "\nUnsigned test build: do not publish these archives." || true
