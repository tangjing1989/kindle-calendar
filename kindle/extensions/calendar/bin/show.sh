#!/bin/sh
# 万年历显示
#   无参数      ：直接把图盖在系统界面上（不动 GUI，点屏幕就恢复，安全）
#   --full      ：停掉系统 UI 全屏接管（会脱离 KUAL 进程树，否则会把自己一起干掉）
#   --paint     ：内部用，实际绘制
DIR=/mnt/us/extensions/calendar
CONF=$DIR/etc/config
LOG=$DIR/var/calendar.log
FB=$DIR/bin/fbink

mkdir -p "$DIR/var"
[ -f "$CONF" ] && . "$CONF"
[ -n "$CAL_W" ] || CAL_W=1072
[ -n "$CAL_H" ] || CAL_H=1448

log() { echo "[$(date '+%F %T')] $*" >> "$LOG"; }

MODE=overlay
case "$1" in
    --full)  MODE=full ;;
    --paint) MODE=fullpaint ;;
esac

# —— 全屏模式：先 detach，再接管，避免 stop lab126_gui 杀死本进程 ——
if [ "$MODE" = full ]; then
    log "request full mode, detaching"
    if command -v setsid >/dev/null 2>&1; then
        setsid /bin/sh "$0" --paint >/dev/null 2>&1 < /dev/null &
    else
        nohup /bin/sh "$0" --paint >/dev/null 2>&1 < /dev/null &
    fi
    exit 0
fi

# —— 选图 ——
IMG=$DIR/var/today.png
if [ ! -f "$IMG" ]; then
    IMG=$(ls -t "$DIR"/var/cal-*.png 2>/dev/null | head -n 1)
fi
if [ -z "$IMG" ] || [ ! -f "$IMG" ]; then
    log "no image available"
    eips -c
    eips -m "缺少万年历图片" 2>/dev/null
    exit 1
fi

FBIN=$(command -v fbink 2>/dev/null)
[ -n "$FBIN" ] || FBIN=$FB
log "mode=$MODE img=$IMG bin=$FBIN"

paint() {
    "$FBIN" -q -c >>"$LOG" 2>&1
    echo "  clear rc=$?" >>"$LOG"
    "$FBIN" -q -f -W GC16 -g "file=$IMG,halign=center,valign=center,w=$CAL_W,h=$CAL_H,dither" >>"$LOG" 2>&1
    rc=$?
    echo "  draw rc=$rc" >>"$LOG"
    if [ $rc -ne 0 ]; then
        "$FBIN" -q -g "file=$IMG" >>"$LOG" 2>&1
        echo "  draw-simple rc=$?" >>"$LOG"
    fi
}

if [ "$MODE" = fullpaint ]; then
    lipc-set-prop com.lab126.powerd preventScreenSaver 1 2>/dev/null
    stop lab126_gui 2>/dev/null || stop framework 2>/dev/null
    sleep 3
    paint
    log "full paint done"
else
    # 覆盖模式：不动 GUI，只是往帧缓冲上盖一层
    if [ -x "$FBIN" ] || [ -n "$(command -v fbink)" ]; then
        paint
    else
        log "fbink missing, fallback to eips"
        eips -c
        eips -g "$IMG"
    fi
    log "overlay paint done"
fi

exit 0