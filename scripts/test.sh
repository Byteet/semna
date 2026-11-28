#!/bin/zsh
# Builds the mock PKCS#11 module and the semna-cli tool, then runs the unit suites against them.
set -e
cd "$(dirname "$0")/.."
swift build --product MockToken
swift build --product semna-cli
swift test "$@"
