#!/bin/sh
# 把万年历扩展拷进已挂载的 Kindle
set -e
KINDLE=${1:-/Volumes/Kindle}
SRC="$(cd "$(dirname "$0")" && pwd)/kindle/extensions/calendar"

[ -d "$KINDLE" ] || { echo "未找到 $KINDLE，请先连接 Kindle"; exit 1; }

DEST="$KINDLE/extensions/calendar"
mkdir -p "$KINDLE/extensions"
rm -rf "$DEST"
cp -R "$SRC" "$DEST"
find "$DEST" -name '*.sh' -exec chmod +x {} \;
# 去掉 macOS 可能带来的 CRLF
find "$DEST" -type f -exec perl -pi -e 's/\r$//' {} \;

echo "已安装到 $DEST"
echo "接下来在 Kindle 上：KUAL → 万年历 → 显示今日万年历"
