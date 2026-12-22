#!/usr/bin/env bash
# Builds a universal, ad-hoc signed build/SEREVON.app. Usage: build-app.sh [--configuration release|debug]
set -euo pipefail

cd "$(dirname "$0")/.."
config=release
if [ "${1:-}" = "--configuration" ]; then config=${2:?missing configuration}; shift 2; fi
[ $# -eq 0 ] && { [ "$config" = release ] || [ "$config" = debug ]; } || { echo "usage: $0 [--configuration release|debug]" >&2; exit 2; }

app=build/SEREVON.app
rm -rf "$app"
mkdir -p "$app/Contents/MacOS"

# One build per arch: a multi-arch swift build needs Xcode. The build systems differ in where each arch lands (swiftbuild shares one bin path), so copy each binary out at once.
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
# Minimum OS is 14, so skip the back-deployment shims; the CLT ships them arm64-only and x86_64 would not link.
for arch in arm64 x86_64; do
  swift build -c "$config" --arch "$arch" --product SEREVON -Xswiftc -runtime-compatibility-version -Xswiftc none
  bin=$(swift build -c "$config" --arch "$arch" --product SEREVON -Xswiftc -runtime-compatibility-version -Xswiftc none --show-bin-path)
  cp "$bin/SEREVON" "$tmp/SEREVON-$arch"
done
lipo -create "$tmp"/SEREVON-* -output "$app/Contents/MacOS/SEREVON"

sed "s/@VERSION@/$(cat VERSION)/g" App/Info.plist.in >"$app/Contents/Info.plist"
plutil -lint "$app/Contents/Info.plist" >/dev/null

# SFBAudioEngine's binary xcframeworks are dynamic and SwiftPM emits them next to the binary as universal
# frameworks; embed them, check each is universal, and point the binary at them.
shopt -s nullglob
fws=("$bin"/*.framework)
if [ ${#fws[@]} -gt 0 ]; then
  mkdir -p "$app/Contents/Frameworks"
  cp -R "${fws[@]}" "$app/Contents/Frameworks/"
  for fw in "$app"/Contents/Frameworks/*.framework; do
    [ "$(lipo -archs "$fw/Versions/A/$(basename "$fw" .framework)" | tr ' ' '\n' | sort | tr '\n' ' ')" = "arm64 x86_64 " ] \
      || { echo "$fw is not universal" >&2; exit 1; }
  done
  install_name_tool -add_rpath @executable_path/../Frameworks "$app/Contents/MacOS/SEREVON"
fi

# Ship each dependency's licence text, one file per dependency (extra files get a suffix). A missing one fails the build.
lic="$app/Contents/Resources/Licenses"
mkdir -p "$lic"
for id in $(grep '"identity"' Package.resolved | sed 's/.*: "\(.*\)".*/\1/'); do
  dir=$(ls .build/checkouts | grep -ix "$id" || true)
  files=(.build/checkouts/"$dir"/LICENSE*)
  [ -n "$dir" ] && [ -f "${files[0]}" ] || { echo "no licence file found for $id in .build/checkouts" >&2; exit 1; }
  for f in "${files[@]}"; do [ -f "$f" ] && cp "$f" "$lic/$id-$(basename "$f")"; done
done
# TagLib is MPL-1.1 or LGPL-2.1; its checkout carries only the MPL text, so ship the LGPL-2.1 text from sndfile.
cp .build/checkouts/sndfile-binary-xcframework/LICENSE.txt "$lic/cxxtaglib-LGPL-2.1.txt"

# No --options runtime: hardened runtime's library validation rejects ad-hoc-signed frameworks.
codesign --force --deep --sign - "$app"
echo "built $app ($config)"
