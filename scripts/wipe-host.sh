#!/bin/bash
# Wipe panel / AWG / xray on EU host. Keeps SSH, backups, /root/*.sh.
set -euo pipefail

echo "=== before ==="
docker ps -a --format 'table {{.Names}}\t{{.Status}}\t{{.Image}}' || true

echo "=== remove amnezia containers ==="
for c in $(docker ps -aq --filter name=amnezia); do
  docker rm -f "$c" || true
done
docker rm -f amnezia-xray 2>/dev/null || true

if [ -d /root/amneziavpnphp ]; then
  (cd /root/amneziavpnphp && docker compose down -v --remove-orphans) 2>/dev/null || true
fi

echo "=== volumes ==="
for v in $(docker volume ls -q | grep -iE 'amnezia|panel' || true); do
  docker volume rm "$v" || true
done

echo "=== dirs ==="
rm -rf /root/amneziavpnphp /opt/amnezia
rm -rf /root/xray-reality* 2>/dev/null || true

docker container prune -f || true
docker network prune -f || true

echo "=== ufw ssh-only ==="
ufw --force reset || true
ufw default deny incoming
ufw default allow outgoing
ufw allow 22/tcp comment 'SSH'
ufw --force enable

echo "=== after ==="
docker ps -a
ufw status
ls /root | head -40
echo DONE
