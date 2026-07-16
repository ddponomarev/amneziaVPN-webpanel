#!/bin/bash
set -euo pipefail
cd /root/amneziavpnphp
docker compose ps
docker compose exec -T web composer install --no-interaction
for i in $(seq 1 20); do
  s=$(docker inspect -f '{{.State.Health.Status}}' amnezia-panel-db 2>/dev/null || echo missing)
  echo "db=$s"
  [ "$s" = "healthy" ] && break
  sleep 3
done
code=$(curl -s -o /dev/null -w '%{http_code}' http://127.0.0.1:8082/ || echo fail)
echo "panel_http=$code"
docker compose ps
ufw status | head -20
