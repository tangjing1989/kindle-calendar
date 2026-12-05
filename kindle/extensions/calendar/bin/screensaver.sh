#!/bin/sh
# 可选：把万年历设为休眠屏保（替换系统内置屏保图，会先备份）
DIR=/mnt/us/extensions/calendar
IMG=$DIR/var/today.png
BK=$DIR/var/screensaver_backup
SS=/usr/share/blanket/screensaver
[ -f "$IMG" ] || { eips -m "请先刷新图片"; exit 1; }
mkdir -p "$BK"
mntroot rw || exit 1
if [ ! -f "$BK/bg_ss00.png" ] && [ -d "$SS" ]; then
    cp -a "$SS"/bg_ss*.png "$BK"/ 2>/dev/null
fi
for f in "$SS"/bg_ss*.png; do
    [ -e "$f" ] || continue
    cp "$IMG" "$f"
done
mntroot ro
eips -c; eips -m "已设为休眠屏保" 2>/dev/null
exit 0
