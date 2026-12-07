#!/bin/sh
# Wake repaint for OpenReader-Yoshi: a single KOReader button.
# Called by wake-watcher.sh after powerd returns to active.

FBINK="/mnt/us/koreader/fbink"
[ -f "$FBINK" ] || FBINK="/usr/bin/fbink"

STATE="$(cat /var/tmp/openreader-state 2>/dev/null)"
SCREEN="$(cat /var/tmp/openreader-screen 2>/dev/null)"

[ "$STATE" = "RUNNING" ] || exit 0
[ "$SCREEN" = "CLOCK" ] && exit 0
[ -e /var/tmp/koreader-pause-keeper ] && exit 0

"$FBINK" -c 2>/dev/null
"$FBINK" -x 2 -y 1 -F TALL -S 2 -h "OPENREADER-YOSHI" 2>/dev/null
"$FBINK" -x 2 -y 6 "──────────────────────────────────" 2>/dev/null
"$FBINK" -x 2 -y 20 -F TALL -S 2 "KOReader" 2>/dev/null
"$FBINK" -x 2 -y 43 "──────────────────────────────────" 2>/dev/null
"$FBINK" -x 2 -y 24 -F TALL -S 2 "Boot KOReader" 2>/dev/null
"$FBINK" -f 2>/dev/null || true

exit 0
