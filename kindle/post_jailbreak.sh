#!/bin/bash
# 越狱成功后的设备端落盘脚本（在 Mac 上跑，Kindle 通过 USB 挂载）
# 用法：bash post_jailbreak.sh [挂载点]，默认 /Volumes/Kindle
set -u

K="${1:-/Volumes/Kindle}"
JB="$K/jb-files"

say() { printf '\033[1m%s\033[0m\n' "$*"; }
warn() { printf '\033[33m%s\033[0m\n' "$*"; }
err()  { printf '\033[31m%s\033[0m\n' "$*"; }

[ -d "$K" ] || { err "找不到挂载点 $K，先插上 Kindle"; exit 1; }
[ -d "$JB" ] || { err "找不到 $JB，越狱文件没放进去？"; exit 1; }

say "== 1/5 检查越狱是否真的成功 =="
if [ -f "$K/kindlebreak_log.txt" ]; then
  tail -5 "$K/kindlebreak_log.txt"
  if [ -f "$K/jb.sh" ] || [ -f "$K/kindlebreak.html" ]; then
    warn "日志存在但越狱文件还在 —— 脚本可能没执行完，建议重试一次漏洞页"
  else
    say "   ✓ 越狱文件已被 jb.sh 自删，越狱成功"
  fi
else
  warn "   ! 没有 kindlebreak_log.txt —— 漏洞页可能还没触发，先回设备开浏览器"
fi

say "== 2/5 清理根目录上的 .bin 与半截更新包 =="
shopt -s nullglob
for f in "$K"/*.bin "$K"/update.bin.tmp.partial; do
  [ -e "$f" ] || continue
  base=$(basename "$f")
  case "$base" in
    Update_hotfix_universal.bin) ;;
    *) rm -f "$f"; echo "   删除 $base" ;;
  esac
done
shopt -u nullglob

say "== 3/5 放置 hotfix（必须留在根目录）=="
cp -f "$JB/Update_hotfix_universal.bin" "$K/Update_hotfix_universal.bin"
ls -lh "$K/Update_hotfix_universal.bin"

say "== 4/5 安装 KUAL / MRPI / 禁 OTA =="
mkdir -p "$K/documents" "$K/extensions" "$K/mrpackages"

# KUAL（PEKI：KUAL.jar + KUAL.sh 放 documents）
tmp=$(mktemp -d)
unzip -o -q "$JB/PEKI.zip" -d "$tmp"
cp -f "$tmp/KUAL.jar" "$tmp/KUAL.sh" "$K/documents/"
chmod +x "$K/documents/KUAL.sh"
echo "   ✓ KUAL -> documents/"

# MRPI（extensions + mrpackages 合并到根目录）
if [ -f "$JB/kual-mrinstaller-khf.zip" ]; then
  unzip -o -q "$JB/kual-mrinstaller-khf.zip" -d "$K"
  echo "   ✓ MRPI -> extensions/ + mrpackages/"
fi

# 禁 OTA 扩展（renameotabin）
if [ -f "$JB/renameotabin.zip" ]; then
  unzip -o -q "$JB/renameotabin.zip" -d "$K/extensions"
  chmod +x "$K/extensions/renameotabin/bin/"*.sh 2>/dev/null
  echo "   ✓ renameotabin -> extensions/renameotabin/"
fi
rm -rf "$tmp"

say "== 5/5 万年历 KUAL 扩展 =="
if [ -d "$JB/extensions/calendar" ]; then
  rm -rf "$K/extensions/calendar"
  cp -R "$JB/extensions/calendar" "$K/extensions/"
  find "$K/extensions/calendar" -type f -exec perl -pi -e 's/\r\n/\n/g' {} \;
  find "$K/extensions/calendar" -type f -exec chmod +x {} \;
  echo "   ✓ extensions/calendar 就绪"
else
  warn "   ! jb-files/extensions/calendar 不存在，跳过"
fi

# 清掉 macOS 在 FAT32 上留的 ._ 影子文件
dot_clean "$K" 2>/dev/null
sync

say ""
say "落盘完成。接下来在 Kindle 上按顺序操作："
cat <<'EOF'
1) 设置 → 右上角三点 → 更新您的 Kindle → 安装 hotfix（电量需 >15%）
2) 装完在图书馆找到 “Run Hotfix” 点开跑一次
3) 重启一次，图书馆里出现 KUAL，点开确认能进菜单
4) KUAL → Rename OTA binaries → Rename（禁掉自动更新，联网前必须做）
5) KUAL → 万年历 → Show Calendar 试跑；确认正常后再 Install Boot Autostart
EOF