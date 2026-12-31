#!/bin/sh
# Builds debs/com.skeuse.mtwatch_<version>_iphoneos-arm.deb from a Skeuse checkout.
# Needs macOS Xcode command line tools (armv7s clang/ld, codesign) and dpkg-deb.
#
#   SKEUSE=/path/to/Skeuse src/com.skeuse.mtwatch/build.sh
set -e
cd "$(dirname "$0")"
SKEUSE=${SKEUSE:-../../../Skeuse}
SKEUSE=$(cd "$SKEUSE" && pwd)
ROOT=$(cd ../.. && pwd)
VERSION=$(sed -n 's/^Version: //p' DEBIAN/control)
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
STAGE="$T/root"
mkdir -p "$STAGE/DEBIAN" "$STAGE/usr/libexec" "$STAGE/System/Library/LaunchDaemons"
install -m 0644 DEBIAN/control "$STAGE/DEBIAN/control"
install -m 0755 DEBIAN/postinst DEBIAN/prerm "$STAGE/DEBIAN/"

# skeuse_mtwatch, same recipe as tools/ondevice/build.sh.
OD="$SKEUSE/tools/ondevice"
xcrun clang -target armv7s-apple-ios6.0 -O1 -marm -fno-builtin -fno-stack-protector -D_FORTIFY_SOURCE=0 \
  -c "$OD/skeuse_mtwatch.c" -o "$T/m.o" 2>&1 | grep -v "incompatible-sysroot\|using sysroot" || true
[ -f "$T/m.o" ] || { echo "skeuse_mtwatch.c did not compile" >&2; exit 1; }
xcrun ld -arch armv7s -platform_version ios 6.0 6.0 -bind_at_load -e _main \
  -o "$T/skeuse_mtwatch" "$T/m.o" "$OD"/tbd/*.tbd
codesign -f -s - "$T/skeuse_mtwatch"
install -m 0755 "$T/skeuse_mtwatch" "$STAGE/usr/libexec/skeuse_mtwatch"
install -m 0644 com.skeuse.mtwatch.plist "$STAGE/System/Library/LaunchDaemons/com.skeuse.mtwatch.plist"

mkdir -p "$ROOT/debs"
OUT="$ROOT/debs/com.skeuse.mtwatch_${VERSION}_iphoneos-arm.deb"
dpkg-deb -Zgzip --root-owner-group -b "$STAGE" "$OUT"
echo "built $OUT"
