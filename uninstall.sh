#!/bin/sh
#
# OpenReader-Yoshi uninstaller.
#
# Removes the automatic boot takeover only (the Upstart configuration).
# The runtime under /mnt/us/extensions/openReader, koreader and .openreader
# are intentionally retained so KindleOS boots normally without destroying
# the installed files.
#

UPSTART="/etc/upstart/openreader-boot.conf"

if [ -f "$UPSTART" ]; then
    rm -f "$UPSTART"
    echo "OpenReader-Yoshi auto-boot disabled."
else
    echo "No OpenReader upstart config found; nothing to do."
fi
exit 0
