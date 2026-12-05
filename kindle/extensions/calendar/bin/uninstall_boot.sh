#!/bin/sh
# 移除开机自启
DIR=/mnt/us/extensions/calendar
mntroot rw || exit 1
rm -f /etc/upstart/calendar.conf
mntroot ro
echo "[$(date '+%F %T')] boot job removed" >> "$DIR/var/calendar.log"
eips -c; eips -m "已取消开机自启" 2>/dev/null
exit 0
