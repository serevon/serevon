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
check "codesign verifies" "$(codesign --verify --deep --strict "$app" >/dev/null 2>&1 && echo yes)" "yes"
check "--version output" "$("$app/Contents/MacOS/SEREVON" --version)" "SEREVON $(cat VERSION)"
formats=$("$app/Contents/MacOS/SEREVON" --formats)
check "--formats lists flac and dsf" "$(echo "$formats" | grep -cx -e flac -e dsf)" "2"

# Every embedded binary is universal.
bad=0
for fw in "$app"/Contents/Frameworks/*.framework; do
  [ -e "$fw" ] || continue
  archs=$(lipo -archs "$fw/Versions/A/$(basename "$fw" .framework)")
  case "$archs" in *arm64*x86_64*|*x86_64*arm64*) ;; *) echo "not universal: $fw ($archs)"; bad=1 ;; esac
done
check "embedded frameworks universal" "$bad" "0"

# Every resolved dependency ships its licence text (redistribution in binary form must reproduce the notices).
lic="$app/Contents/Resources/Licenses"
check "licence folder exists" "$([ -d "$lic" ] && echo yes)" "yes"
missing=""
for id in $(grep '"identity"' Package.resolved | sed 's/.*: "\(.*\)".*/\1/'); do
  ls "$lic" 2>/dev/null | grep -qi "^$id[.-]" || missing="$missing $id"
done
check "licence file for every dependency" "$missing" ""
nfw=$(ls -d "$app"/Contents/Frameworks/*.framework 2>/dev/null | wc -l | tr -d ' ')
check "at least one licence per framework plus the static libraries" "$([ "$(ls "$lic" 2>/dev/null | wc -l)" -ge $((nfw + 2)) ] && echo yes)" "yes"

# The app links nothing outside the system, @rpath or @executable_path.
outside=$(otool -L "$app/Contents/MacOS/SEREVON" | awk '/^\t/ {print $1}' | grep -v -e '^/usr/lib/' -e '^/System/' -e '^@rpath/' -e '^@executable_path/' || true)
check "links only system and bundled libraries" "$outside" ""

[ "$fails" -eq 0 ] && echo "bundle ok" || { echo "$fails failed"; exit 1; }
