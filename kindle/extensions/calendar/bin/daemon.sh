#!/bin/sh
# 常驻守护：开机接管屏幕，跨日自动换图
DIR=/mnt/us/extensions/calendar
LOG=$DIR/var/calendar.log
mkdir -p "$DIR/var"
CUR=""

log() { echo "[$(date '+%F %T')] $*" >> "$LOG"; }

# 等网络与系统就绪
sleep 25

while :; do
    TODAY=$(date '+%Y-%m-%d')
    if [ "$TODAY" != "$CUR" ]; then
        "$DIR/bin/fetch.sh"
        if [ -f "$DIR/var/today.png" ]; then
            "$DIR/bin/show.sh"
            CUR="$TODAY"
            log "day switched: $TODAY"
        fi
    fi
    sleep 300
done