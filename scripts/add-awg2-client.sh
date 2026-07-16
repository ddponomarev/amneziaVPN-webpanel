#!/bin/bash
# Add one AmneziaWG2 peer (unique keys). Usage: bash add-awg2-client.sh client-name [10.8.1.X]
set -euo pipefail

NAME="${1:-}"
[[ -n "$NAME" ]] || { echo "Usage: $0 client-name [client_ip]"; exit 1; }

CNAME="${AWG_CONTAINER:-amnezia-awg2}"
DATADIR=/opt/amnezia/awg2-real
CONF="$DATADIR/awg0.conf"
PUBLIC_IP="${PUBLIC_IP:-$(curl -4 -fsS --max-time 10 ifconfig.me)}"
CLIENT_IP="${2:-}"

[[ -f "$CONF" ]] || { echo "Missing $CONF — run install-awg2.sh first"; exit 1; }

CLIENT_PRIV=$(docker exec "$CNAME" awg genkey)
CLIENT_PUB=$(printf '%s' "$CLIENT_PRIV" | docker exec -i "$CNAME" awg pubkey)
SERVER_PUB=$(docker exec "$CNAME" awg show | awk '/public key:/{print $3; exit}')
PSK=$(awk '/^PresharedKey/{print $3; exit}' "$CONF" 2>/dev/null || cat "$DATADIR/psk.key")
[[ -n "$PSK" ]] || PSK=$(docker exec "$CNAME" awg genpsk)

if [[ -z "$CLIENT_IP" ]]; then
  # next free .N in 10.8.1.2+
  USED=$(grep -oE '10\.8\.1\.[0-9]+' "$CONF" | awk -F. '{print $4}' | sort -n | uniq)
  N=2
  while echo "$USED" | grep -qx "$N"; do N=$((N+1)); done
  CLIENT_IP="10.8.1.$N"
fi

JC=$(awk '/^Jc /{print $3;exit}' "$CONF")
JMIN=$(awk '/^Jmin /{print $3;exit}' "$CONF")
JMAX=$(awk '/^Jmax /{print $3;exit}' "$CONF")
S1=$(awk '/^S1 /{print $3;exit}' "$CONF"); S2=$(awk '/^S2 /{print $3;exit}' "$CONF")
S3=$(awk '/^S3 /{print $3;exit}' "$CONF"); S4=$(awk '/^S4 /{print $3;exit}' "$CONF")
H1=$(awk '/^H1 /{print $3;exit}' "$CONF"); H2=$(awk '/^H2 /{print $3;exit}' "$CONF")
H3=$(awk '/^H3 /{print $3;exit}' "$CONF"); H4=$(awk '/^H4 /{print $3;exit}' "$CONF")
PORT=$(awk '/^ListenPort /{print $3;exit}' "$CONF")

cat >> "$CONF" <<EOF

[Peer]
PublicKey = ${CLIENT_PUB}
PresharedKey = ${PSK}
AllowedIPs = ${CLIENT_IP}/32
EOF

docker exec "$CNAME" sh -c "awg-quick down /opt/amnezia/awg/awg0.conf 2>/dev/null || true; awg-quick up /opt/amnezia/awg/awg0.conf"
bash /root/ensure-awg-up.sh >/dev/null || true

OUT="/root/${NAME}.conf"
cat > "$OUT" <<EOF
[Interface]
Address = ${CLIENT_IP}/32
DNS = 1.1.1.1, 1.0.0.1
PrivateKey = ${CLIENT_PRIV}
Jc = ${JC}
Jmin = ${JMIN}
Jmax = ${JMAX}
S1 = ${S1}
S2 = ${S2}
S3 = ${S3}
S4 = ${S4}
H1 = ${H1}
H2 = ${H2}
H3 = ${H3}
H4 = ${H4}
MTU = 1280

[Peer]
PublicKey = ${SERVER_PUB}
PresharedKey = ${PSK}
AllowedIPs = 0.0.0.0/0, ::/0
Endpoint = ${PUBLIC_IP}:${PORT}
PersistentKeepalive = 25
EOF
chmod 600 "$OUT"

echo "OK client=$NAME ip=$CLIENT_IP"
echo "CONF=$OUT"
echo "Import this file in Amnezia (one device only)."
cat "$OUT"
