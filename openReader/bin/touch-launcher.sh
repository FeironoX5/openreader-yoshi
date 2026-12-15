#!/bin/sh
#
# OpenReader-Yoshi launcher: one button, one job — boot KOReader.
# Kindle Touch / K5 (yoshi, fw 5.3.7.3). 600x800 panel, IR touch (zforce,
# /dev/input/event3) raw 0..4095 -> panel mapping; 5s delayed takeover is
# done by openreader-upstart-launch.sh before this ever runs.
#
# The button can also be pushed remotely over the USB link by writing a
# single line "X,Y" (raw touch coordinates) into /mnt/us/.openreader/button —
# the same .openreader/cmd file-queue pattern the boot layer uses.
#

SCRIPT_DIR="$(dirname "$0")"
FBINK="/mnt/us/koreader/fbink"
TOUCH_READER="$SCRIPT_DIR/touch_reader"
[ ! -f "$FBINK" ] && FBINK="/usr/bin/fbink"
OPENREADER_K5_VERSION="0.2.0"

OPENREADER_DIR="/mnt/us/.openreader"
BUTTON_FILE="$OPENREADER_DIR/button"
FRONTLIGHT_ENABLED=0
FRONTLIGHT_LAST_LEVEL=600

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

get_screen_size() {
    SCREEN_WIDTH=600
    SCREEN_HEIGHT=800
    TOOLBAR_LINE=45
}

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
    [ -z "$RAW_X" ] || [ -z "$RAW_Y" ] && echo unknown && return
    X=$(( (RAW_X * 600) / 4095 ))
    Y=$(( (RAW_Y * 800) / 4095 ))
    if [ "$Y" -ge 175 ] && [ "$Y" -lt 270 ]; then
        echo "1"
        return
    fi
    echo "unknown"
}

launch_koreader() {
    if [ ! -f "/mnt/us/koreader/koreader.sh" ]; then
        $FBINK -c
        $FBINK -x 2 -y 10 -pmh "KOReader not installed!"
        $FBINK -x 2 -y 12 -pm "Touch anywhere to return..."
        "$TOUCH_READER" /dev/input/event3 </dev/null >/dev/null 2>&1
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

main() {
    # one launcher per boot.
    PIDFILE=/var/tmp/openreader-launcher.pid
    if [ -f "$PIDFILE" ] && kill -0 $(cat "$PIDFILE") 2>/dev/null; then
        exit 0
    fi
    echo $$ > "$PIDFILE"
    mkdir -p "$OPENREADER_DIR" /var/tmp 2>/dev/null
    stop_services
    get_screen_size
    CURRENT_SELECTION=""


    trap 'STATE=$(cat /var/tmp/openreader-state 2>/dev/null); case "$STATE" in KOREADER|KTERM) ;; *) restore_services ;; esac' INT TERM EXIT

    REPAINT_NEEDED=1
    while true; do
        if [ "$REPAINT_NEEDED" = "1" ]; then
            draw_menu ""
            REPAINT_NEEDED=0
        fi
        echo "MAIN" > /var/tmp/openreader-screen
        if [ -f "$BUTTON_FILE" ]; then
            COORDS=$(cat "$BUTTON_FILE")
            rm -f "$BUTTON_FILE"
            [ -z "$COORDS" ] && continue
            X=$(echo "$COORDS" | cut -d',' -f1)
            Y=$(echo "$COORDS" | cut -d',' -f2)
            BUTTON=$(get_button_from_coords "$X" "$Y")
            case "$BUTTON" in
                1)
                    draw_menu "1"
                    sleep 1
                    launch_koreader
                    REPAINT_NEEDED=1
                    ;;
            esac
        fi
        sleep 5
    done
}

main
