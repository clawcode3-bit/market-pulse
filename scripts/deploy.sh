#!/usr/bin/env bash
# 市场脉搏 · 服务器部署脚本
#
# 在服务器上、仓库根目录执行：
#   ./scripts/deploy.sh
#
# 做的事：按当前 checkout 构建 Docker 镜像 → 替换正在运行的 container →
# 等待 /api/health 通过；失败时自动回滚到上一个镜像。
#
# 平时不需要手动执行：本地 `git push deploy main` 后，服务器 bare 仓库的
# post-receive 钩子会更新工作区并调用本脚本。
set -euo pipefail

cd "$(dirname "$0")/.."

IMAGE="market-pulse"
CONTAINER="${CONTAINER:-market-pulse}"
PORT="${PORT:-5173}"

VERSION="$(sed -n 's/^[[:space:]]*"version"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' package.json | head -n 1)"
if [ -z "$VERSION" ]; then
  echo "[deploy] 无法从 package.json 读取 version" >&2
  exit 1
fi
NEW_TAG="${IMAGE}:${VERSION}"

echo "[deploy] $(date '+%F %T') 开始部署 $(git log -1 --format='%h %s' 2>/dev/null || echo '?') → ${NEW_TAG}"

# 1) 先把当前正在用的镜像打上 rollback 标签，再构建。
#    注意顺序：构建会用同名 tag 覆盖 0.1.3 / latest，旧镜像随后会被 Docker 回收，
#    所以必须在这之前留住它，否则健康检查失败时没有东西可回滚。
PREV_IMAGE="$(docker inspect -f '{{.Image}}' "$CONTAINER" 2>/dev/null || true)"
if [ -n "$PREV_IMAGE" ]; then
  docker tag "$PREV_IMAGE" "${IMAGE}:rollback"
fi

# 2) 构建新镜像。构建失败时旧容器仍在服务，线上不受影响。
docker build -t "${NEW_TAG}" -t "${IMAGE}:latest" .

# 3) 替换容器。与最初的 docker run 参数保持一致：端口 5173、自动重启、无挂载。
docker rm -f "$CONTAINER" >/dev/null 2>&1 || true
docker run -d --name "$CONTAINER" --restart unless-stopped -p "${PORT}:5173" "${NEW_TAG}" >/dev/null

# 4) 等健康检查通过（容器里 /api/health 只返回本地状态，不访问上游）。
code=""
for i in $(seq 1 30); do
  code="$(curl -s -o /dev/null -w '%{http_code}' --max-time 2 "http://127.0.0.1:${PORT}/api/health" || true)"
  if [ "$code" = "200" ]; then
    echo "[deploy] OK：${NEW_TAG} 已上线（health 200，用时 ${i}s）"
    docker ps --filter "name=^/${CONTAINER}$" --format '{{.Names}}  {{.Image}}  {{.Status}}'
    exit 0
  fi
  sleep 1
done

echo "[deploy] 健康检查失败（最后状态码：${code:-无}），输出容器日志并回滚" >&2
docker logs --tail 40 "$CONTAINER" >&2 || true
if [ -n "$PREV_IMAGE" ] && docker image inspect "$PREV_IMAGE" >/dev/null 2>&1; then
  docker rm -f "$CONTAINER" >/dev/null 2>&1 || true
  docker run -d --name "$CONTAINER" --restart unless-stopped -p "${PORT}:5173" "${IMAGE}:rollback" >/dev/null
  echo "[deploy] 已回滚到上一个镜像 ${PREV_IMAGE}" >&2
fi
exit 1
