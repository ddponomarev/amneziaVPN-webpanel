#!/bin/bash
# nginx reverse-proxy to panel on 127.0.0.1:8082 with self-signed TLS on public IP.
set -euo pipefail

PANEL_UPSTREAM="${PANEL_UPSTREAM:-127.0.0.1:8082}"
PUBLIC_IP="${PUBLIC_IP:-$(curl -4 -fsS --max-time 10 ifconfig.me || hostname -I | awk '{print $1}')}"
CERT_DIR=/etc/nginx/ssl
CRT="$CERT_DIR/panel.crt"
KEY="$CERT_DIR/panel.key"

export DEBIAN_FRONTEND=noninteractive
apt-get update -qq
apt-get install -y -qq nginx openssl

mkdir -p "$CERT_DIR"
if [[ ! -f "$CRT" || ! -f "$KEY" ]]; then
  openssl req -x509 -nodes -newkey rsa:2048 \
    -keyout "$KEY" -out "$CRT" -days 825 \
    -subj "/CN=${PUBLIC_IP}" \
    -addext "subjectAltName=IP:${PUBLIC_IP}"
  chmod 600 "$KEY"
  chmod 644 "$CRT"
  echo "OK self-signed cert for IP ${PUBLIC_IP}"
else
  echo "OK reuse existing cert"
fi

cat > /etc/nginx/sites-available/amnezia-panel <<EOF
server {
    listen 80 default_server;
    listen [::]:80 default_server;
    server_name _;
    return 301 https://\$host\$request_uri;
}

server {
    listen 443 ssl http2;
    listen [::]:443 ssl http2;
    server_name _;

    ssl_certificate     ${CRT};
    ssl_certificate_key ${KEY};
    ssl_protocols       TLSv1.2 TLSv1.3;
    ssl_session_cache   shared:SSL:10m;

    client_max_body_size 32m;

    location / {
        proxy_pass http://${PANEL_UPSTREAM};
        proxy_http_version 1.1;
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto https;
        proxy_read_timeout 300s;
        proxy_send_timeout 300s;
    }
}
EOF

ln -sfn /etc/nginx/sites-available/amnezia-panel /etc/nginx/sites-enabled/amnezia-panel
rm -f /etc/nginx/sites-enabled/default

nginx -t
systemctl enable nginx
systemctl restart nginx

ufw allow 80/tcp comment 'HTTP redirect' || true
ufw allow 443/tcp comment 'HTTPS panel' || true
ufw status numbered || true

echo "PANEL_URL=https://${PUBLIC_IP}"
curl -k -sI "https://127.0.0.1/" | head -5 || true
echo DONE
