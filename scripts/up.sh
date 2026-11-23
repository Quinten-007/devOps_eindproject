#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

for f in apps/todo-app/.env apps/vaultwarden/.env apps/traefik/.env apps/traefik/auth/users; do
  [ -f "$f" ] || { echo "ONTBREEKT: $f"; exit 1; }
done

docker network inspect proxy_net >/dev/null 2>&1 || docker network create proxy_net

for app in memos statische-site todo-app uptime-kuma vaultwarden traefik; do
  echo "==> $app"
  (cd "apps/$app" && docker compose up -d --build)
done

docker ps --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"