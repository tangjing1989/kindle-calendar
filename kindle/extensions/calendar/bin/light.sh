#!/bin/sh
# 万年历 —— 背光控制（PW3 无环境光传感器，手动/定时两档）
DIR=/mnt/us/extensions/calendar
CONF=$DIR/etc/config
STATE=$DIR/var/light.level
LOG=$DIR/var/calendar.log
mkdir -p "$DIR/var"
[ -f "$CONF" ] && . "$CONF"

[ -n "$LIGHT_DAY" ] || LIGHT_DAY=14
[ -n "$LIGHT_NIGHT" ] || LIGHT_NIGHT=4
[ -n "$LIGHT_MAX" ] || LIGHT_MAX=24

log() { echo "[$(date '+%F %T')] light: $*" >> "$LOG"; }

cur() {
    [ -f "$STATE" ] && cat "$STATE" || echo "$LIGHT_DAY"
}

# 0-24 → 0-254 写 sysfs；探测 tps6116x 与通用 backlight 两条路径
apply() {
    v=$1
    [ "$v" -lt 0 ] && v=0
    [ "$v" -gt "$LIGHT_MAX" ] && v=$LIGHT_MAX
    raw=$(( v * 254 / LIGHT_MAX ))
    for p in /sys/devices/system/fl_tps6116x/fl_tps6116x0/fl_intensity \
             /sys/class/backlight/*/brightness; do
        [ -w "$p" ] 2>/dev/null && echo -n "$raw" > "$p" 2>/dev/null
    done
    echo "$v" > "$STATE"
    log "level=$v (raw=$raw)"
}

case "$1" in
    up)   apply $(( $(cur) + 2 )) ;;
    down) apply $(( $(cur) - 2 )) ;;
    off)  apply 0 ;;
    day)  apply "$LIGHT_DAY" ;;
    night) apply "$LIGHT_NIGHT" ;;
    set)  apply "${2:-$LIGHT_DAY}" ;;
    *)    log "unknown arg: $1" ;;
esac
exit 0