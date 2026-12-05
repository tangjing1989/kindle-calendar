#!/bin/sh
# 注册开机自启（需要 root，KUAL 内可直接运行）
DIR=/mnt/us/extensions/calendar
JOB=/etc/upstart/calendar.conf
LOG=$DIR/var/calendar.log

mntroot rw || exit 1

cat > "$JOB" <<'EOF'
start on started lab126_gui
stop on stopping lab126_gui

respawn
respawn limit 3 60

script
    /mnt/us/extensions/calendar/bin/daemon.sh
end script
EOF

mntroot ro
echo "[$(date '+%F %T')] boot job installed" >> "$LOG"
eips -c
eips -m "已设为开机自启" 2>/dev/null
exit 0