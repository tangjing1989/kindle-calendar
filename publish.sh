#!/bin/sh
# 用法: ./publish.sh git@github.com:USER/REPO.git
set -e
REMOTE="$1"
[ -n "$REMOTE" ] || { echo "用法: ./publish.sh <git 仓库地址>"; exit 1; }

git remote remove origin 2>/dev/null || true
git remote add origin "$REMOTE"
git branch -M main
git push -u origin main

REPO=$(echo "$REMOTE" | sed -e 's/.*://' -e 's|.*/||' -e 's/\.git$//')
USER=$(echo "$REMOTE" | sed -e 's/.*[:/]\([^/]*\)\/[^/]*$/\1/')
echo
echo "已推送。接下来："
echo "1. 仓库 Settings → Actions → General → Workflow permissions 选 Read and write"
echo "2. Actions → render-calendar → Run workflow 手动跑一次"
echo "3. 约 1 分钟后访问:"
echo "   https://cdn.jsdelivr.net/gh/${USER}/${REPO}@assets/today.png"
