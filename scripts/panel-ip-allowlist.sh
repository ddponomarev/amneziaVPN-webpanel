#!/bin/bash
# Restrict panel TCP 80/443 to allowlisted IPs. VPN UDP/443 stays public.
# Override: PANEL_ALLOW_IPS="1.2.3.4 5.6.7.8" bash panel-ip-allowlist.sh
set -euo pipefail

# Defaults match current owner IPs; override via env for new installs
IPS=(${PANEL_ALLOW_IPS:-5.140.80.178 212.33.251.81 46.146.223.193})

echo "=== before ==="
ufw status numbered || true

ufw --force delete allow 80/tcp 2>/dev/null || true
ufw --force delete allow 443/tcp 2>/dev/null || true
while true; do
  NUM=$(ufw status numbered | sed -n 's/^\[\s*\([0-9]\+\)\]\s\+80\/tcp.*Anywhere.*/\1/p' | head -1)
  [[ -n "${NUM:-}" ]] || break
  ufw --force delete "$NUM"
done
while true; do
  NUM=$(ufw status numbered | sed -n 's/^\[\s*\([0-9]\+\)\]\s\+443\/tcp.*Anywhere.*/\1/p' | head -1)
  [[ -n "${NUM:-}" ]] || break
  ufw --force delete "$NUM"
done

# drop previous panel-http/https from-IP rules (rebuild)
while true; do
  NUM=$(ufw status numbered | sed -n 's/^\[\s*\([0-9]\+\)\]\s\+80\/tcp.*panel-http.*/\1/p' | head -1)
  [[ -n "${NUM:-}" ]] || break
  ufw --force delete "$NUM"
done
while true; do
  NUM=$(ufw status numbered | sed -n 's/^\[\s*\([0-9]\+\)\]\s\+443\/tcp.*panel-https.*/\1/p' | head -1)
  [[ -n "${NUM:-}" ]] || break
  ufw --force delete "$NUM"
done

for ip in "${IPS[@]}"; do
  ufw allow from "$ip" to any port 80 proto tcp comment "panel-http"
  ufw allow from "$ip" to any port 443 proto tcp comment "panel-https"
done

ufw allow 22/tcp comment 'SSH' || true
ufw allow 443/udp comment 'AmneziaWG' || true

mkdir -p /etc/nginx/snippets
{
  for ip in "${IPS[@]}"; do echo "allow $ip;"; done
  echo "deny all;"
} > /etc/nginx/snippets/panel-allowlist.conf

CONF=/etc/nginx/sites-available/amnezia-panel
if [[ -f "$CONF" ]]; then
  if ! grep -q 'panel-allowlist.conf' "$CONF"; then
    sed -i 's/server_name _;/server_name _;\n    include \/etc\/nginx\/snippets\/panel-allowlist.conf;/' "$CONF"
  fi
  nginx -t
  systemctl reload nginx
fi

echo "=== after ==="
ufw status numbered
echo "Panel TCP allowlist: ${IPS[*]}"
echo "VPN UDP 443 remains open"
echo DONE
