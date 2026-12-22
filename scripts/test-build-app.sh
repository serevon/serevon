#!/usr/bin/env bash
# Builds build/SEREVON.app and asserts the bundle is universal, well-formed and ad-hoc signed.
set -euo pipefail

cd "$(dirname "$0")/.."
app=build/SEREVON.app
fails=0

# check <name> <actual> <expected>
check() {
  if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1 (wanted '$3', got '$2')"; fails=$((fails + 1)); fi
}
plist() { plutil -extract "$1" raw "$app/Contents/Info.plist"; }

scripts/build-app.sh

archs=$(lipo -archs "$app/Contents/MacOS/SEREVON" | tr ' ' '\n' | sort | tr '\n' ' ')
check "universal binary" "$archs" "arm64 x86_64 "
check "bundle identifier" "$(plist CFBundleIdentifier)" "io.github.serevon.SEREVON"
check "minimum system version" "$(plist LSMinimumSystemVersion)" "14.0"
check "short version matches VERSION" "$(plist CFBundleShortVersionString)" "$(cat VERSION)"
check "music usage description set" "$([ -n "$(plist NSAppleMusicUsageDescription)" ] && echo yes)" "yes"
check "codesign verifies" "$(codesign --verify --deep --strict "$app" 2>&1 && echo yes)" "yes"
check "--version output" "$("$app/Contents/MacOS/SEREVON" --version)" "SEREVON 0.1.0-dev"

[ "$fails" -eq 0 ] && echo "bundle ok" || { echo "$fails failed"; exit 1; }
