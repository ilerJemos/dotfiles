#!/bin/sh
# scripts/update.sh - 拉取最新并重新链接
set -eu
REPO=$(CDPATH= cd "$(dirname "$0")/.." && pwd)
cd "$REPO"
[ -e .git ] || { echo '当前目录没有 Git 仓库。' >&2; exit 1; }
changes=$(git status --porcelain)
[ -z "$changes" ] || { echo '仓库中有本地改动，请先处理再更新。' >&2; exit 1; }
echo "==> git pull"
git pull --ff-only
echo "==> 重新链接"
exec "$REPO/scripts/link.sh"
