#!/bin/sh
# 退出全屏，恢复系统界面
DIR=/mnt/us/extensions/calendar
LOG=$DIR/var/calendar.log
echo "[$(date '+%F %T')] stop show" >> "$LOG"

# 结束守护进程
(pkill -f "calendar/bin/daemon.sh" 2>/dev/null)

lipc-set-prop com.lab126.powerd preventScreenSaver 0 2>/dev/null
start lab126_gui 2>/dev/null || start framework 2>/dev/null
sleep 1
eips -c 2>/dev/null
exit 0