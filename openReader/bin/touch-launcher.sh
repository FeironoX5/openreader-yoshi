#!/bin/sh
#
# OpenReader-Yoshi launcher: one button, one job — boot KOReader.
# Kindle Touch / K5 (yoshi, fw 5.3.7.3). 600x800 panel, IR touch (zforce,
# /dev/input/event3) raw 0..4095 -> panel mapping; 5s delayed takeover is
# done by openreader-upstart-launch.sh before this ever runs.
#

SCRIPT_DIR="$(dirname "$0")"
FBINK="/mnt/us/koreader/fbink"
TOUCH_READER="$SCRIPT_DIR/touch_reader"
[ ! -f "$FBINK" ] && FBINK="/usr/bin/fbink"
OPENREADER_K5_VERSION="0.2.0"

FRONTLIGHT_ENABLED=0
FRONTLIGHT_LAST_LEVEL=600

# --- framework keeper: keep Amazon UI parts suspended while we run -----
stop_services() {
    if [ "$OPENREADER_BOOT_MODE" = "1" ]; then
        FRAMEWORK_WAS_RUNNING=0
        lipc-set-prop com.lab126.powerd preventScreenSaver 0 2>/dev/null
        return
    fi
    FRAMEWORK_WAS_RUNNING=1
    lipc-set-prop com.lab126.powerd preventScreenSaver 0 2>/dev/null
    killall -STOP cvm 2>/dev/null || true
    killall -STOP lipc-wait-event 2>/dev/null || true
    killall -STOP framework 2>/dev/null || true
    killall -STOP pillow 2>/dev/null || true
}

restore_services() {
    killall -CONT cvm 2>/dev/null || true
    killall -CONT lipc-wait-event 2>/dev/null || true
    killall -CONT framework 2>/dev/null || true
    killall -CONT pillow 2>/dev/null || true
}

# --- display geometry: K5 panel, not fb0 stride -------------------------
get_screen_size() {
    SCREEN_WIDTH=600
    SCREEN_HEIGHT=800
    TOOLBAR_LINE=45
}

# raw 0..4095 -> 600x800 panel (inverse of the input map)
draw_menu() {
    SELECTED=$1
    $FBINK -c
    $FBINK -x 2 -y 1 -F TALL -S 2 -h "OPENREADER-YOSHI"
    $FBINK -x 2 -y 6 "──────────────────────────────────"
    if [ "$SELECTED" = "1" ]; then
        $FBINK -x 2 -y 20 -F TALL -S 2 -h "KOReader"
    else
        $FBINK -x 2 -y 20 -F TALL -S 2 "KOReader"
    fi
    $FBINK -x 2 -y 43 "──────────────────────────────────"
    $FBINK -x 2 -y 24 -F TALL -S 2 "Boot KOReader"
}

get_button_from_coords() {
    RAW_X=$1
    RAW_Y=$2
    X=$((RAW_X * 600 / 4095))
    Y=$((RAW_Y * 800 / 4095))
    if [ "$Y" -ge 175 ] && [ "$Y" -lt 270 ]; then
        echo "1"
        return
    fi
    echo "unknown"
}

# --- KOReader handoff: synchronous; Amazon service state stays ours ----
launch_koreader() {
    if [ ! -f "/mnt/us/koreader/koreader.sh" ]; then
        $FBINK -c
        $FBINK -x 2 -y 10 -pmh "KOReader not installed!"
        $FBINK -x 2 -y 12 -pm "Touch anywhere to return..."
        "$TOUCH_READER" /dev/input/event3 2>/dev/null >/dev/null
        return
    fi
    killall -TERM touch_reader 2>/dev/null
    echo "KOREADER" > /var/tmp/openreader-state
    $FBINK -c
    $FBINK -x 2 -y 12 -pmh "Launching KOReader..."
    sleep 1

    cd /mnt/us/koreader || {
        rm -f /var/tmp/koreader-pause-keeper
        echo "RUNNING" > /var/tmp/openreader-state
        return
    }

    SHIM_DIR="/var/tmp/openreader-koreader-shims"
    rm -rf "$SHIM_DIR"
    mkdir -p "$SHIM_DIR"
    printf '#!/bin/sh\nexit 0\n' > "$SHIM_DIR/start"
    printf '#!/bin/sh\nexit 0\n' > "$SHIM_DIR/stop"
    chmod 755 "$SHIM_DIR/start" "$SHIM_DIR/stop"
    OLD_PATH="$PATH"
    export PATH="$SHIM_DIR:$PATH"

    ./koreader.sh --framework_stop
    KO_RC=$?

    PATH="$OLD_PATH"
    export PATH
    rm -rf "$SHIM_DIR"

    stop lab126_gui 2>/dev/null || true
    stop framework 2>/dev/null || true
    stop pillow 2>/dev/null || true
    stop blanket 2>/dev/null || true
    stop cmd 2>/dev/null || true
    stop phd 2>/dev/null || true
    stop pmond 2>/dev/null || true
    stop tmd 2>/dev/null || true
    stop webreader 2>/dev/null || true
    stop kfxreader 2>/dev/null || true
    killall -STOP cvm 2>/dev/null || true
    killall -STOP lipc-wait-event 2>/dev/null || true
    killall -STOP framework 2>/dev/null || true
    killall -STOP pillow 2>/dev/null || true
    lipc-set-prop com.lab126.powerd preventScreenSaver 0 2>/dev/null

    rm -f /var/tmp/koreader-pause-keeper
    echo "RUNNING" > /var/tmp/openreader-state
    $FBINK -c 2>/dev/null
    $FBINK -f 2>/dev/null
    cd "$SCRIPT_DIR" 2>/dev/null || true
    return $KO_RC
}

# --- main loop: one button ------------------------------------------------
main() {
    stop_services
    get_screen_size
    CURRENT_SELECTION=""

    trap 'STATE=$(cat /var/tmp/openreader-state 2>/dev/null); case "$STATE" in KOREADER|KTERM) ;; *) restore_services ;; esac' INT TERM EXIT

    while true; do
        echo "MAIN" > /var/tmp/openreader-screen
        draw_menu "$CURRENT_SELECTION"
        COORDS="$("$TOUCH_READER" /dev/input/event3 2>/dev/null)"
        [ -z "$COORDS" ] && continue
        X=$(echo "$COORDS" | cut -d',' -f1)
        Y=$(echo "$COORDS" | cut -d',' -f2)
        BUTTON=$(get_button_from_coords "$X" "$Y")
        case "$BUTTON" in
            1)
                CURRENT_SELECTION="1"
                draw_menu "$CURRENT_SELECTION"
                sleep 1
                launch_koreader
                CURRENT_SELECTION=""
                ;;
            unknown)
                CURRENT_SELECTION=""
                ;;
        esac
    done
}

main
