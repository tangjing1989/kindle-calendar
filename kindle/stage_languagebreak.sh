#!/bin/bash
# LanguageBreak 内容铺盘脚本（两次复制都用它）
# 用法：bash stage_languagebreak.sh [挂载点]，默认 /Volumes/Kindle
set -u
K="${1:-/Volumes/Kindle}"
SRC="/tmp/lb/LanguageBreak"

[ -d "$K" ] || { echo "找不到 $K：先在 Kindle 搜索框输 ;uzb 让电脑出盘"; exit 1; }
[ -d "$SRC" ] || { echo "找不到 $SRC"; exit 1; }

# 第一次复制前清掉之前 KindleBreak 的残留（已经用不上了）
for f in jb.sh kindlebreak.html kindlebreak.jxr; do
  [ -e "$K/$f" ] && rm -f "$K/$f" && echo "移除 $f"
done

# 铺 LanguageBreak 内容（合并覆盖）
cp -R "$SRC/." "$K/" || exit 1
chmod +x "$K/jb"

dot_clean "$K" 2>/dev/null
sync

echo "--- 根目录 ---"
ls -la "$K"
echo "--- documents/dictionaries ---"
ls -la "$K/documents/dictionaries" 2>/dev/null