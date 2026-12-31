#!/bin/sh
# Builds debs/com.skeuse.fullscreen_<version>_iphoneos-arm.deb from a Skeuse checkout.
# Needs macOS Xcode command line tools (armv7s clang/ld, codesign) and dpkg-deb.
#
#   SKEUSE=/path/to/Skeuse src/com.skeuse.fullscreen/build.sh
set -e
cd "$(dirname "$0")"
SKEUSE=${SKEUSE:-../../../Skeuse}
SKEUSE=$(cd "$SKEUSE" && pwd)
ROOT=$(cd ../.. && pwd)
VERSION=$(sed -n 's/^Version: //p' DEBIAN/control)
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
STAGE="$T/root"
DL="$STAGE/Library/MobileSubstrate/DynamicLibraries"
mkdir -p "$STAGE/DEBIAN" "$DL"
install -m 0644 DEBIAN/control "$STAGE/DEBIAN/control"
install -m 0755 DEBIAN/postinst "$STAGE/DEBIAN/"

# SkeuseFullScreen + its Substrate filter, same recipe as tools/build_fullscreen.sh.
"$SKEUSE/tools/build_fullscreen.sh" "$T/fs" >/dev/null
[ -f "$T/fs/SkeuseFullScreen.dylib" ] && [ -f "$T/fs/SkeuseFullScreen.plist" ] || { echo "build_fullscreen.sh produced nothing" >&2; exit 1; }
install -m 0755 "$T/fs/SkeuseFullScreen.dylib" "$DL/SkeuseFullScreen.dylib"
install -m 0644 "$T/fs/SkeuseFullScreen.plist" "$DL/SkeuseFullScreen.plist"

mkdir -p "$ROOT/debs"
OUT="$ROOT/debs/com.skeuse.fullscreen_${VERSION}_iphoneos-arm.deb"
dpkg-deb -Zgzip --root-owner-group -b "$STAGE" "$OUT"
echo "built $OUT"
