#!/bin/sh
# 还原系统自带屏保
DIR=/mnt/us/extensions/calendar
BK=$DIR/var/screensaver_backup
SS=/usr/share/blanket/screensaver
[ -d "$BK" ] || exit 1
mntroot rw || exit 1
cp -a "$BK"/*.png "$SS"/ 2>/dev/null
mntroot ro
eips -c; eips -m "已还原屏保" 2>/dev/null
