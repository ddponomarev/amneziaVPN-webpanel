#!/bin/bash
set -euo pipefail

cd /root/amneziavpnphp
cp -n .env.example .env || cp .env.example .env

DB_PASS=$(openssl rand -hex 16)
DB_ROOT=$(openssl rand -hex 16)
JWT=$(openssl rand -hex 32)
ADMIN_PASS=$(openssl rand -base64 18 | tr -d '/+=' | head -c 20)

sed -i "s|^DB_PASSWORD=.*|DB_PASSWORD=${DB_PASS}|" .env
sed -i "s|^DB_ROOT_PASSWORD=.*|DB_ROOT_PASSWORD=${DB_ROOT}|" .env
sed -i "s|^ADMIN_EMAIL=.*|ADMIN_EMAIL=admin@vpn.local|" .env
sed -i "s|^ADMIN_PASSWORD=.*|ADMIN_PASSWORD=${ADMIN_PASS}|" .env
sed -i "s|^JWT_SECRET=.*|JWT_SECRET=${JWT}|" .env
sed -i "s|^DEFAULT_LOCALE=.*|DEFAULT_LOCALE=ru|" .env
sed -i "s|^APP_ENV=.*|APP_ENV=production|" .env

cat > /root/amneziavpnphp/CREDENTIALS.txt <<EOF
ADMIN_EMAIL=admin@vpn.local
ADMIN_PASSWORD=${ADMIN_PASS}
PANEL_LOCAL=http://127.0.0.1:8082
ACCESS=ssh -i KEY -L 8082:127.0.0.1:8082 root@EU_HOST
Then open http://127.0.0.1:8082 in browser
EOF
chmod 600 .env CREDENTIALS.txt

# Bind panel and MySQL to localhost only
sed -i 's|"8082:80"|"127.0.0.1:8082:80"|' docker-compose.yml
sed -i 's|"3309:3306"|"127.0.0.1:3309:3306"|' docker-compose.yml

echo "=== ports ==="
grep -E '8082|3309' docker-compose.yml
echo "=== credentials written to CREDENTIALS.txt ==="
