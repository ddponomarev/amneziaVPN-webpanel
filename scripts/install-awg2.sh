#!/bin/bash
# Install real AmneziaWG 2.0 (amneziawg-go) with host network on UDP/443.
# Does NOT use the weak panel amnezia-wg (AWG1) image.
set -euo pipefail

PUBLIC_IP="${PUBLIC_IP:-$(curl -4 -fsS --max-time 10 ifconfig.me || true)}"
LISTEN_PORT="${LISTEN_PORT:-443}"
SUBNET="${VPN_SUBNET:-10.8.1.0/24}"
SERVER_ADDR="${SERVER_ADDR:-10.8.1.1/24}"
CNAME="${AWG_CONTAINER:-amnezia-awg2}"
WORKDIR=/opt/amnezia/amnezia-awg2-real
DATADIR=/opt/amnezia/awg2-real

[[ -n "$PUBLIC_IP" ]] || { echo "Set PUBLIC_IP="; exit 1; }

mkdir -p "$WORKDIR" "$DATADIR"

cat > "$WORKDIR/Dockerfile" <<'DOCKER'
FROM amneziavpn/amneziawg-go:latest
LABEL maintainer="AmneziaVPN"
RUN apk add --no-cache bash curl dumb-init
RUN apk --update upgrade --no-cache
RUN mkdir -p /opt/amnezia
COPY start.sh /opt/amnezia/start.sh
RUN chmod a+x /opt/amnezia/start.sh
ENTRYPOINT [ "dumb-init", "/opt/amnezia/start.sh" ]
CMD [ "" ]
DOCKER

cat > "$WORKDIR/start.sh" <<'SH'
#!/bin/bash
set -e
CONF=/opt/amnezia/awg/awg0.conf
echo "Container startup"
for i in $(seq 1 30); do [ -f "$CONF" ] && break; sleep 1; done
awg-quick down "$CONF" 2>/dev/null || true
if [ -f "$CONF" ]; then awg-quick up "$CONF"; echo "AWG2 up"; else echo "No conf"; fi
iptables -A INPUT -i awg0 -j ACCEPT 2>/dev/null || true
iptables -A FORWARD -i awg0 -j ACCEPT 2>/dev/null || true
iptables -A FORWARD -o awg0 -j ACCEPT 2>/dev/null || true
iptables -A FORWARD -i awg0 -o eth0 -s 10.8.1.0/24 -j ACCEPT 2>/dev/null || true
iptables -A FORWARD -m state --state ESTABLISHED,RELATED -j ACCEPT 2>/dev/null || true
iptables -t nat -A POSTROUTING -s 10.8.1.0/24 -o eth0 -j MASQUERADE 2>/dev/null || true
tail -f /dev/null
SH
chmod +x "$WORKDIR/start.sh"

echo "=== build ==="
docker build -t amnezia-awg2-real:latest "$WORKDIR"

if [[ ! -f "$DATADIR/awg0.conf" ]]; then
  echo "=== generate server keys + awg0.conf ==="
  PRIV=$(docker run --rm --entrypoint awg amnezia-awg2-real:latest genkey)
  PUB=$(printf '%s' "$PRIV" | docker run --rm -i --entrypoint awg amnezia-awg2-real:latest pubkey)
  PSK=$(docker run --rm --entrypoint awg amnezia-awg2-real:latest genpsk)
  JC=5; JMIN=10; JMAX=50
  S1=46; S2=66; S3=16; S4=1
  H1="158554986-831113296"
  H2="1003272483-1882118634"
  H3="2111291227-2133559133"
  H4="2138492172-2145082018"
  cat > "$DATADIR/awg0.conf" <<EOF
[Interface]
PrivateKey = ${PRIV}
Address = ${SERVER_ADDR}
ListenPort = ${LISTEN_PORT}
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
EOF
  printf '%s\n' "$PRIV" > "$DATADIR/server_private.key"
  printf '%s\n' "$PUB" > "$DATADIR/server_public.key"
  printf '%s\n' "$PSK" > "$DATADIR/psk.key"
  chmod 600 "$DATADIR"/*
  echo "SERVER_PUBLIC_KEY=$PUB"
else
  echo "=== reuse existing $DATADIR/awg0.conf ==="
  PUB=$(cat "$DATADIR/server_public.key" 2>/dev/null || true)
  PSK=$(cat "$DATADIR/psk.key" 2>/dev/null || true)
fi

echo "=== run host-network container ==="
docker rm -f "$CNAME" 2>/dev/null || true
docker run -d --name "$CNAME" \
  --restart always \
  --network host \
  --privileged \
  --cap-add NET_ADMIN \
  --cap-add SYS_MODULE \
  --device /dev/net/tun \
  -v /lib/modules:/lib/modules \
  -v "$DATADIR":/opt/amnezia/awg \
  amnezia-awg2-real:latest

sleep 2
bash /root/ensure-awg-up.sh || true

# Sync panel DB template + server keys if panel exists
if docker ps --format '{{.Names}}' | grep -qx amnezia-panel-web; then
  PUB=${PUB:-$(awk '/public key:/{print $3;exit}' <<<"$(docker exec "$CNAME" awg show)")}
  PSK=${PSK:-$(awk '/^PresharedKey/{print $3;exit}' "$DATADIR/awg0.conf" || true)}
  docker exec -i amnezia-panel-web php <<PHP
<?php
require "/var/www/html/vendor/autoload.php";
require "/var/www/html/inc/Config.php";
Config::load("/var/www/html/.env");
require "/var/www/html/inc/DB.php";
\$pdo = DB::conn();
\$awg = json_encode([
  "JC"=>5,"JMIN"=>10,"JMAX"=>50,"S1"=>46,"S2"=>66,"S3"=>16,"S4"=>1,
  "H1"=>"158554986-831113296","H2"=>"1003272483-1882118634",
  "H3"=>"2111291227-2133559133","H4"=>"2138492172-2145082018",
]);
\$pdo->exec("UPDATE vpn_servers SET vpn_port=${LISTEN_PORT}, status='active' WHERE id=1");
if ("$PUB" !== "") {
  \$pdo->prepare("UPDATE vpn_servers SET server_public_key=?, awg_params=? WHERE id=1")->execute(["$PUB", \$awg]);
}
if ("$PSK" !== "") {
  \$pdo->prepare("UPDATE vpn_servers SET preshared_key=? WHERE id=1")->execute(["$PSK"]);
}
\$tmpl = <<<'TMPL'
[Interface]
Address = {{client_ip}}/32
DNS = {{dns_servers}}
PrivateKey = {{private_key}}
Jc = {{Jc}}
Jmin = {{Jmin}}
Jmax = {{Jmax}}
S1 = {{S1}}
S2 = {{S2}}
S3 = {{S3}}
S4 = {{S4}}
H1 = {{H1}}
H2 = {{H2}}
H3 = {{H3}}
H4 = {{H4}}
MTU = 1280

[Peer]
PublicKey = {{server_public_key}}
PresharedKey = {{preshared_key}}
AllowedIPs = 0.0.0.0/0, ::/0
Endpoint = {{server_host}}:{{server_port}}
PersistentKeepalive = 25
TMPL;
\$pdo->prepare("UPDATE protocols SET output_template=? WHERE slug='awg2'")->execute([\$tmpl]);
echo "panel synced\n";
PHP
fi

echo "=== verify ==="
ss -ulnp | grep ":${LISTEN_PORT}" || true
docker exec "$CNAME" awg show
echo "PUBLIC_IP=$PUBLIC_IP LISTEN_PORT=$LISTEN_PORT"
echo "Clients: create in panel OR bash /root/add-awg2-client.sh NAME"
echo DONE
