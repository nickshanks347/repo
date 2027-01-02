#!/bin/sh
# Builds debs/com.skeuse.facetime_<version>_iphoneos-arm.deb from a Skeuse checkout.
# Needs macOS Xcode command line tools (armv7s clang/ld, codesign) and dpkg-deb.
#
#   SKEUSE=/path/to/Skeuse src/com.skeuse.facetime/build.sh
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

"$SKEUSE/tools/build_facetime.sh" "$T/ft" >/dev/null
[ -f "$T/ft/SkeuseFaceTime.dylib" ] && [ -f "$T/ft/SkeuseFaceTime.plist" ] || { echo "build_facetime.sh produced nothing" >&2; exit 1; }
install -m 0755 "$T/ft/SkeuseFaceTime.dylib" "$DL/SkeuseFaceTime.dylib"
install -m 0644 "$T/ft/SkeuseFaceTime.plist" "$DL/SkeuseFaceTime.plist"

mkdir -p "$ROOT/debs"
OUT="$ROOT/debs/com.skeuse.facetime_${VERSION}_iphoneos-arm.deb"
dpkg-deb -Zgzip --root-owner-group -b "$STAGE" "$OUT"
echo "built $OUT"
