#!/bin/sh
mkdir -p /out
cd /app

(
  while :; do
    python render_calendar.py --width "$CAL_W" --height "$CAL_H" --out /out/today.png \
      --note "每日 00:05 自动刷新" || echo "render failed"
    sleep 600
  done
) &

exec python -m http.server 8080 --directory /out
