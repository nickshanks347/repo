#!/bin/sh
# Builds debs/com.skeuse.vibe_<version>_iphoneos-arm.deb from a Skeuse checkout.
# Needs macOS Xcode command line tools (armv7s clang/ld, codesign) and dpkg-deb.
#
#   SKEUSE=/path/to/Skeuse src/com.skeuse.vibe/build.sh
set -e
cd "$(dirname "$0")"
SKEUSE=${SKEUSE:-../../../Skeuse}
SKEUSE=$(cd "$SKEUSE" && pwd)
ROOT=$(cd ../.. && pwd)
VERSION=$(sed -n 's/^Version: //p' DEBIAN/control)
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
STAGE="$T/root"
mkdir -p "$STAGE/DEBIAN" "$STAGE/usr/lib" "$STAGE/usr/libexec"
install -m 0644 DEBIAN/control "$STAGE/DEBIAN/control"
install -m 0755 DEBIAN/postinst DEBIAN/prerm "$STAGE/DEBIAN/"

# libSkeuSE6sVibe.dylib, same recipe as tools/build_6s_vibe.sh (PR21).
"$SKEUSE/tools/build_6s_vibe.sh" "$T/libSkeuSE6sVibe.dylib" >/dev/null
[ -f "$T/libSkeuSE6sVibe.dylib" ] || { echo "build_6s_vibe.sh produced nothing" >&2; exit 1; }
install -m 0755 "$T/libSkeuSE6sVibe.dylib" "$STAGE/usr/lib/libSkeuSE6sVibe.dylib"

# skeuse_vibe_plist: edits mediaserverd's LaunchDaemon plist (binary) to inject or drop the dylib.
xcrun clang -target armv7s-apple-ios6.0 -O1 -marm -fno-stack-protector -fno-builtin -D_FORTIFY_SOURCE=0 \
  -Wall -Wno-incompatible-sysroot -c skeuse_vibe_plist.c -o "$T/p.o"
xcrun ld -arch armv7s -platform_version ios 6.0 6.0 -bind_at_load -e _main \
  -o "$T/skeuse_vibe_plist" "$T/p.o" skeuse_vibe_plist_system.tbd skeuse_vibe_plist_cf.tbd
codesign -f -s - "$T/skeuse_vibe_plist"
install -m 0755 "$T/skeuse_vibe_plist" "$STAGE/usr/libexec/skeuse_vibe_plist"

mkdir -p "$ROOT/debs"
OUT="$ROOT/debs/com.skeuse.vibe_${VERSION}_iphoneos-arm.deb"
dpkg-deb -Zgzip --root-owner-group -b "$STAGE" "$OUT"
echo "built $OUT"
