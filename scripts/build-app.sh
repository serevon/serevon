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
# shortcut: the Command Line Tools ship libswiftCompatibility56.a for arm64 only, but SFBAudioEngine force-loads it
# on x86_64. The shims only back-deploy before macOS 12 (we need 14), so alias the symbol to satisfy the linker;
# drop this once the CLT ships an x86_64 slice (Xcode already does).
compat=$(dirname "$(xcrun -f swiftc)")/../lib/swift/macosx/libswiftCompatibility56.a
for arch in arm64 x86_64; do
  extra=()
  if [ "$arch" = x86_64 ] && ! lipo -archs "$compat" 2>/dev/null | grep -qw x86_64; then
    extra=(-Xlinker -alias -Xlinker _main -Xlinker '__swift_FORCE_LOAD_$_swiftCompatibility56')
  fi
  swift build -c "$config" --arch "$arch" ${extra[@]+"${extra[@]}"}
  bin=$(swift build -c "$config" --arch "$arch" --show-bin-path)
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

# No --options runtime: hardened runtime's library validation rejects ad-hoc-signed frameworks.
codesign --force --deep --sign - "$app"
echo "built $app ($config)"
