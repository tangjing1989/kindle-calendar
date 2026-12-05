#!/bin/sh
# 常驻守护：开机接管屏幕，跨日自动换图，按时段调背光
DIR=/mnt/us/extensions/calendar
CONF=$DIR/etc/config
LOG=$DIR/var/calendar.log
mkdir -p "$DIR/var"
[ -f "$CONF" ] && . "$CONF"
[ -n "$NIGHT_START" ] || NIGHT_START=22
[ -n "$NIGHT_END" ] || NIGHT_END=7
CUR=""

log() { echo "[$(date '+%F %T')] $*" >> "$LOG"; }

apply_light() {
    h=$(date +%H)
    if [ "$h" -ge "$NIGHT_START" ] || [ "$h" -lt "$NIGHT_END" ]; then
        "$DIR/bin/light.sh" night
    else
        "$DIR/bin/light.sh" day
    fi
}

# 等网络与系统就绪
sleep 25

while :; do
    apply_light
    TODAY=$(date '+%Y-%m-%d')
    if [ "$TODAY" != "$CUR" ]; then
        "$DIR/bin/fetch.sh"
        if [ -f "$DIR/var/today.png" ]; then
            "$DIR/bin/show.sh" --full
            CUR="$TODAY"
            log "day switched: $TODAY"
        fi
    fi
    sleep 300
done