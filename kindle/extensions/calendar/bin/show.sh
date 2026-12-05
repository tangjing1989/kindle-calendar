#!/bin/sh
# 万年历 —— 全屏接管屏幕
DIR=/mnt/us/extensions/calendar
IMG=$DIR/var/today.png
LOG=$DIR/var/calendar.log

log() { echo "[$(date '+%F %T')] $*" >> "$LOG"; }

if [ ! -f "$IMG" ]; then
    eips -c
    eips -m "缺少 today.png" 2>/dev/null
    log "no image"
    exit 1
fi

log "start show"

# 阻止休眠屏保覆盖
lipc-set-prop com.lab126.powerd preventScreenSaver 1 2>/dev/null

# 停掉系统 UI，接管帧缓冲
stop lab126_gui 2>/dev/null || stop framework 2>/dev/null
sleep 2

# 优先 FBInk（支持灰度与局部刷新），退回 eips
if command -v fbink >/dev/null 2>&1; then
    fbink -q -c
    fbink -q -g "file=$IMG,halign=center,valign=center,w=$CAL_W,h=$CAL_H,dither" 2>>"$LOG" \
        || fbink -q -g "file=$IMG" 2>>"$LOG"
else
    eips -c
    eips -g "$IMG"
fi

log "painted"