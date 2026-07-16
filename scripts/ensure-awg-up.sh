#!/bin/bash
# Bring AmneziaWG2 (awg0) up + NAT/forward. Safe to re-run (no reload if already up).
set -euo pipefail

CNAME="${AWG_CONTAINER:-amnezia-awg2}"
CONF=/opt/amnezia/awg/awg0.conf
SUBNET="${VPN_SUBNET:-10.8.1.0/24}"

if ! docker ps --format '{{.Names}}' | grep -qx "$CNAME"; then
  echo "Container $CNAME not running"
  docker ps -a --filter "name=$CNAME"
  exit 1
fi

# Fix Address .0 -> .1 if needed (host mount or in-container)
fix_addr() {
  local f=$1
  [[ -f "$f" ]] || return 0
  if grep -qE '^Address = .*\.0/' "$f"; then
    sed -i -E 's|^(Address = )([0-9]+\.[0-9]+\.[0-9]+)\.0/|\1\2.1/|' "$f"
    echo "address_fixed $f"
  fi
}
fix_addr /opt/amnezia/awg2-real/awg0.conf
docker exec "$CNAME" sh -c "
  if grep -qE '^Address = .*\\.0/' $CONF; then
    sed -i -E 's|^(Address = )([0-9]+\\.[0-9]+\\.[0-9]+)\\.0/|\\1\\2.1/|' $CONF
    echo address_fixed_container
  fi
" 2>/dev/null || true

if docker exec "$CNAME" awg show awg0 >/dev/null 2>&1; then
  echo "awg0 already up — skip reload"
else
  docker exec "$CNAME" sh -c "awg-quick down $CONF 2>/dev/null || true; awg-quick up $CONF"
fi

docker exec "$CNAME" sh -c '
sysctl -w net.ipv4.ip_forward=1 >/dev/null 2>&1 || true
iptables -P FORWARD ACCEPT
iptables -C FORWARD -i awg0 -j ACCEPT 2>/dev/null || iptables -I FORWARD 1 -i awg0 -j ACCEPT
iptables -C FORWARD -o awg0 -j ACCEPT 2>/dev/null || iptables -I FORWARD 1 -o awg0 -j ACCEPT
iptables -t nat -C POSTROUTING -s '"$SUBNET"' -o eth0 -j MASQUERADE 2>/dev/null || iptables -t nat -I POSTROUTING 1 -s '"$SUBNET"' -o eth0 -j MASQUERADE
' 2>/dev/null || true

sysctl -w net.ipv4.ip_forward=1 >/dev/null
IFACE=$(ip route | awk '{if ($1=="default") {print $5; exit}}')
iptables -t nat -C POSTROUTING -s "$SUBNET" -o "$IFACE" -j MASQUERADE 2>/dev/null \
  || iptables -t nat -I POSTROUTING 1 -s "$SUBNET" -o "$IFACE" -j MASQUERADE
iptables -C FORWARD -s "$SUBNET" -j ACCEPT 2>/dev/null || iptables -I FORWARD 1 -s "$SUBNET" -j ACCEPT
iptables -C FORWARD -d "$SUBNET" -m conntrack --ctstate RELATED,ESTABLISHED -j ACCEPT 2>/dev/null \
  || iptables -I FORWARD 1 -d "$SUBNET" -m conntrack --ctstate RELATED,ESTABLISHED -j ACCEPT

echo "IFACE=$IFACE"
docker exec "$CNAME" awg show
echo DONE
