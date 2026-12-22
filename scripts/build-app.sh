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

# One build per arch: a multi-arch swift build needs Xcode. Both land in the same bin path, so copy each out at once.
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
for arch in arm64 x86_64; do
  swift build -c "$config" --arch "$arch"
  bin=$(swift build -c "$config" --arch "$arch" --show-bin-path)
  cp "$bin/SEREVON" "$tmp/SEREVON-$arch"
done
lipo -create "$tmp"/SEREVON-* -output "$app/Contents/MacOS/SEREVON"

sed "s/@VERSION@/$(cat VERSION)/g" App/Info.plist.in >"$app/Contents/Info.plist"
plutil -lint "$app/Contents/Info.plist" >/dev/null

# shortcut: frameworks come from the last (x86_64) build, assumed universal; revisit with SFBAudioEngine (Task 5).
shopt -s nullglob
fws=("$bin"/*.framework)
if [ ${#fws[@]} -gt 0 ]; then
  mkdir -p "$app/Contents/Frameworks"
  cp -R "${fws[@]}" "$app/Contents/Frameworks/"
  install_name_tool -add_rpath @executable_path/../Frameworks "$app/Contents/MacOS/SEREVON"
fi

# No --options runtime: hardened runtime's library validation rejects ad-hoc-signed frameworks.
codesign --force --deep --sign - "$app"
echo "built $app ($config)"
