#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
mode="${1:-native}"
case "$mode" in
  native) architectures=("$(uname -m)") ;;
  universal) architectures=(arm64 x86_64) ;;
  *) echo "Usage: ./build.sh [native|universal]" >&2; exit 2 ;;
esac
out="$PWD/build"
version=$(plutil -extract CFBundleShortVersionString raw Info.plist)
archive="$out/SafariHome-$version-$mode.zip"
mkdir -p "$out"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
contents="$tmp/SafariHome.app/Contents"
mkdir -p "$contents/MacOS" "$contents/Resources"
plutil -lint Info.plist
cp Info.plist "$contents/"
cp Resources/SafariHome.icns LICENSE NOTICE "$contents/Resources/"
binaries=()
for arch in "${architectures[@]}"; do
  binary="$tmp/SafariHome-$arch"
  xcrun swiftc -O -module-name SafariHome -module-cache-path "$out/modules" \
    -target "$arch-apple-macosx14.0" Sources/*.swift -o "$binary"
  binaries+=("$binary")
done
xcrun lipo -create "${binaries[@]}" -output "$contents/MacOS/SafariHome"
codesign --force --sign - --identifier local.zv3zdochka.SafariHome "$tmp/SafariHome.app"
codesign --verify --strict --all-architectures "$tmp/SafariHome.app"
ditto -c -k --noextattr --norsrc --keepParent "$tmp/SafariHome.app" "$tmp/release.zip"
ditto -x -k "$tmp/release.zip" "$tmp/check"
codesign --verify --strict --all-architectures "$tmp/check/SafariHome.app"
mv "$tmp/release.zip" "$archive"
echo "Built $archive"
