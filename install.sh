#!/bin/sh
#
# OpenReader-Yoshi installer (Kindle Touch / K5, yoshi, fw 5.3.7.3).
#
# Copies the openReader runtime onto the userstore and installs the Upstart
# boot configuration last. Never reboots by itself.
#

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
RUNTIME="$SCRIPT_DIR/openReader"
UPSTART_SRC="$RUNTIME/openreader-boot.conf"

TARGET="/mnt/us/extensions/openReader"
UPSTART_TARGET="/etc/upstart/openreader-boot.conf"

fail() { echo "ERROR: $*"; exit 1; }

[ -d "$RUNTIME" ] || fail "openReader runtime not found next to installer"
[ -f "$UPSTART_SRC" ] || fail "upstart config missing from runtime"
[ -d /mnt/us/extensions ] || mkdir -p /mnt/us/extensions

rm -rf "$TARGET"
mkdir -p "$TARGET"
cp -a "$RUNTIME/." "$TARGET/"

chmod +x "$TARGET/bin/"*.sh "$TARGET/bin/touch_reader" 2>/dev/null || true

cp "$UPSTART_SRC" "$UPSTART_TARGET" || fail "could not install upstart config"
chmod 644 "$UPSTART_TARGET"

echo "OpenReader-Yoshi staged. Reboot to boot into the launcher."
echo "To undo: uninstall.sh (removes only the upstart config; files stay)."
exit 0
