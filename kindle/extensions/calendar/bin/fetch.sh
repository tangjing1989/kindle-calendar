#!/bin/sh
# 万年历 —— 拉取今日图片（支持 CDN / GitHub / 自建服务）
DIR=/mnt/us/extensions/calendar
CONF=$DIR/etc/config
IMG=$DIR/var/today.png
LOG=$DIR/var/calendar.log
mkdir -p "$DIR/var"

[ -f "$CONF" ] && . "$CONF"
TPL="$CAL_URL"
[ -n "$TPL" ] || TPL="https://cdn.jsdelivr.net/gh/USER/REPO@assets/cal-{date}.png"

DAY=$(date +%Y%m%d)
URL=$(echo "$TPL" | sed "s/{date}/$DAY/g")

log() { echo "[$(date '+%F %T')] $*" >> "$LOG"; }

# 用 magic number 判断是不是 PNG，避免 grep 处理二进制文件的行为差异
is_png() {
    [ -s "$1" ] && [ "$(head -c 4 "$1" | od -An -tx1 | tr -d ' \n')" = "89504e47" ]
}

# 老固件的 CA 可能过期，先正常校验，失败再 -k 重试（只是公开图片）
get() {
    if command -v curl >/dev/null 2>&1; then
        curl -sSL --max-time 30 -o "$IMG.tmp" "$URL" || \
        curl -sSkL --max-time 30 -o "$IMG.tmp" "$URL"
    else
        wget -q -T 30 -O "$IMG.tmp" "$URL"
    fi
}

if get && is_png "$IMG.tmp"; then
    mv "$IMG.tmp" "$IMG"
    log "fetched $URL ($(wc -c < "$IMG") bytes)"
    exit 0
fi

rm -f "$IMG.tmp"
log "fetch failed: $URL"
# 扩展连不上（部分网络会拦 jsDelivr）时退回固定名 today.png
FIXED=$(echo "$TPL" | sed "s|cal-{date}.png|today.png|")
if [ "$FIXED" != "$TPL" ] && [ ! -f "$IMG" ]; then
    log "fallback: $FIXED"
    URL="$FIXED"
    if get && is_png "$IMG.tmp"; then
        mv "$IMG.tmp" "$IMG"
        log "fetched fallback"
        exit 0
    fi
    rm -f "$IMG.tmp"
fi

[ -f "$IMG" ] && exit 0
exit 1