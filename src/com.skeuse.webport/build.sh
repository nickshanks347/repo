#!/bin/sh
# Builds debs/com.skeuse.webport_<version>_iphoneos-arm.deb (metapackage, no files). Needs dpkg-deb.
set -e
cd "$(dirname "$0")"
ROOT=$(cd ../.. && pwd)
VERSION=$(sed -n 's/^Version: //p' DEBIAN/control)
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
STAGE="$T/root"
mkdir -p "$STAGE/DEBIAN"
install -m 0644 DEBIAN/control "$STAGE/DEBIAN/control"
install -m 0755 DEBIAN/postinst "$STAGE/DEBIAN/"

mkdir -p "$ROOT/debs"
OUT="$ROOT/debs/com.skeuse.webport_${VERSION}_iphoneos-arm.deb"
dpkg-deb -Zgzip --root-owner-group -b "$STAGE" "$OUT"
echo "built $OUT"
