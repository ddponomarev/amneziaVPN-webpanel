#!/bin/bash
# Create panel+VPN backup on EU VPS → /root/backups/
set -euo pipefail

STAMP=$(date -u +%Y%m%d_%H%M%S)
DEST=/root/backups/amnezia_${STAMP}
mkdir -p "$DEST"

echo "[1] MySQL dump (root inside container)"
docker exec amnezia-panel-db sh -c \
  'mysqldump -uroot -p"$MYSQL_ROOT_PASSWORD" --single-transaction --routines --triggers "$MYSQL_DATABASE"' \
  > "$DEST/amnezia_panel.sql"

echo "[2] AWG2 config (awg0)"
# host bind mount path preferred
if [[ -f /opt/amnezia/awg2-real/awg0.conf ]]; then
  cp -a /opt/amnezia/awg2-real/awg0.conf "$DEST/awg0.conf"
  cp -a /opt/amnezia/awg2-real/*.key "$DEST/" 2>/dev/null || true
elif docker exec amnezia-awg2 test -f /opt/amnezia/awg/awg0.conf 2>/dev/null; then
  docker cp amnezia-awg2:/opt/amnezia/awg/awg0.conf "$DEST/awg0.conf"
else
  echo "WARN: awg0.conf not found" > "$DEST/awg0.conf.MISSING"
fi
docker exec amnezia-awg2 awg show > "$DEST/awg_show.txt" 2>/dev/null \
  || docker exec amnezia-awg2 wg show > "$DEST/awg_show.txt" 2>/dev/null \
  || true

echo "[3] Panel secrets (server-only copies)"
cp -a /root/amneziavpnphp/.env "$DEST/panel.env" 2>/dev/null || true
cp -a /root/amneziavpnphp/CREDENTIALS.txt "$DEST/CREDENTIALS.txt" 2>/dev/null || true
cp -a /root/amneziavpnphp/panel_deploy_ed25519 "$DEST/panel_deploy_ed25519" 2>/dev/null || true
cp -a /root/amneziavpnphp/panel_deploy_ed25519.pub "$DEST/panel_deploy_ed25519.pub" 2>/dev/null || true

echo "[4] Meta / firewall / nginx"
{
  echo "stamp=$STAMP"
  echo "host=$(hostname -f 2>/dev/null || hostname)"
  echo "ip=$(curl -4 -s --max-time 3 ifconfig.me || true)"
  echo "container=amnezia-awg2"
  echo "vpn=AmneziaWG2 awg0 UDP/443 host-network"
  docker ps --format '{{.Names}} {{.Status}} {{.Ports}}' | grep amnezia || true
  echo "--- ufw ---"
  ufw status numbered 2>/dev/null || true
} > "$DEST/meta.txt"
cp -a /etc/nginx/sites-available/amnezia-panel "$DEST/nginx-amnezia-panel" 2>/dev/null || true
cp -a /etc/nginx/snippets/panel-allowlist.conf "$DEST/panel-allowlist.conf" 2>/dev/null || true

TAR=/root/backups/amnezia_${STAMP}.tar.gz
tar -C /root/backups -czf "$TAR" "amnezia_${STAMP}"
rm -rf "$DEST"

ls -1t /root/backups/amnezia_*.tar.gz 2>/dev/null | tail -n +15 | xargs -r rm -f

echo "OK $TAR"
ls -lh "$TAR"
