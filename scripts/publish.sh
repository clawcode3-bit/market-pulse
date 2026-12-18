#!/usr/bin/env bash
# 一键发布：提交本地改动 → 推 GitHub → 推服务器并自动部署。
# 用法:
#   ./scripts/publish.sh "feat: 这次更新了什么"
#   ./scripts/publish.sh        # 没有改动时只推送已有提交；有改动时用默认提交信息
set -euo pipefail

cd "$(dirname "$0")/.."

BRANCH="$(git rev-parse --abbrev-ref HEAD)"
if [ "$BRANCH" != "main" ]; then
  echo "[publish] 当前分支是 $BRANCH；只有 main 会触发自动部署，请先切回 main。" >&2
  exit 1
fi

MSG="${1:-chore: update site $(date '+%Y-%m-%d %H:%M')}"

echo "[publish] 1/4 提交本地改动 ..."
git add -A
if git diff --cached --quiet; then
  echo "[publish] 没有新的本地改动，继续推送已有提交。"
else
  git commit -m "$MSG"
fi

echo "[publish] 2/4 与 GitHub 同步 ..."
PULLED=0
for i in 1 2 3; do
  if git -c http.version=HTTP/1.1 pull --rebase --autostash origin main; then
    PULLED=1
    break
  fi
  echo "[publish] 第 $i 次拉取 GitHub 失败（网络问题或冲突）。" >&2
  if [ "$i" -lt 3 ]; then sleep 4; fi
done
if [ "$PULLED" -ne 1 ]; then
  echo "[publish] 拉取 GitHub 失败；本地提交已保留，网络恢复后重跑本脚本即可。" >&2
  exit 1
fi

echo "[publish] 3/4 推送到 GitHub ..."
PUSHED=0
for i in 1 2 3; do
  if git -c http.version=HTTP/1.1 push origin main; then
    PUSHED=1
    break
  fi
  echo "[publish] 第 $i 次推送 GitHub 失败（可能是 GitHub 网络问题）。" >&2
  if [ "$i" -lt 3 ]; then sleep 4; fi
done
if [ "$PUSHED" -ne 1 ]; then
  echo "[publish] 推送 GitHub 失败；本地提交已保留，网络恢复后重跑本脚本即可。" >&2
  exit 1
fi

echo "[publish] 4/4 推送到线上服务器（自动构建、重启、健康检查）..."
git push deploy main

echo "[publish] 完成：GitHub 已同步，线上已更新。"
