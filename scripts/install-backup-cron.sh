#!/bin/bash
# Install daily backup cron on server.
set -euo pipefail

SCRIPT=/root/backup-create.sh
if [[ ! -x "$SCRIPT" ]]; then
  echo "Missing $SCRIPT — copy scripts/backup-create.sh to /root/ first"
  exit 1
fi

cat > /etc/cron.d/amnezia-backup <<EOF
15 3 * * * root $SCRIPT >> /var/log/amnezia-backup.log 2>&1
EOF
chmod 644 /etc/cron.d/amnezia-backup
echo "Cron installed: /etc/cron.d/amnezia-backup"
cat /etc/cron.d/amnezia-backup
