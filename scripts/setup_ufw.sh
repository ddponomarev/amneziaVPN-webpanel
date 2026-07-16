#!/bin/bash
# Base firewall: SSH + VPN UDP. Panel TCP is added by panel-ip-allowlist.sh
# Usage: VPN_PORT=443 bash setup_ufw.sh
set -euo pipefail

VPN_PORT="${VPN_PORT:-443}"
VPN_SUBNET="${VPN_SUBNET:-10.8.1.0/24}"

echo "=== before (VPN_PORT=$VPN_PORT) ==="
ufw status verbose || true

sed -i 's/^DEFAULT_FORWARD_POLICY=.*/DEFAULT_FORWARD_POLICY="ACCEPT"/' /etc/default/ufw
grep -q '^DEFAULT_FORWARD_POLICY=' /etc/default/ufw || echo 'DEFAULT_FORWARD_POLICY="ACCEPT"' >> /etc/default/ufw

ufw --force reset
sed -i 's/^DEFAULT_FORWARD_POLICY=.*/DEFAULT_FORWARD_POLICY="ACCEPT"/' /etc/default/ufw

ufw default deny incoming
ufw default allow outgoing
ufw default allow routed || true

ufw allow 22/tcp comment 'SSH'
ufw allow "${VPN_PORT}/udp" comment 'AmneziaWG2'

ufw --force enable
iptables -P FORWARD ACCEPT 2>/dev/null || true

IFACE=$(ip route | awk '{if ($1=="default") {print $5; exit}}')
sysctl -w net.ipv4.ip_forward=1 >/dev/null
iptables -t nat -C POSTROUTING -s "$VPN_SUBNET" -o "$IFACE" -j MASQUERADE 2>/dev/null \
  || iptables -t nat -I POSTROUTING 1 -s "$VPN_SUBNET" -o "$IFACE" -j MASQUERADE
iptables -C FORWARD -s "$VPN_SUBNET" -j ACCEPT 2>/dev/null || iptables -I FORWARD 1 -s "$VPN_SUBNET" -j ACCEPT
iptables -C FORWARD -d "$VPN_SUBNET" -m conntrack --ctstate RELATED,ESTABLISHED -j ACCEPT 2>/dev/null \
  || iptables -I FORWARD 1 -d "$VPN_SUBNET" -m conntrack --ctstate RELATED,ESTABLISHED -j ACCEPT

echo "=== after ==="
ufw status numbered
echo "Next: bash /root/panel-ip-allowlist.sh   # panel TCP 80/443 from your IPs only"
echo DONE
