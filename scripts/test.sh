#!/bin/zsh
# Builds the mock PKCS#11 module, then runs the unit suite against it.
set -e
cd "$(dirname "$0")/.."
swift build --product MockToken
swift test "$@"
