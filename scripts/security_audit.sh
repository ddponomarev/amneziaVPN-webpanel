#!/bin/bash
set -euo pipefail
echo "=== UFW ==="
ufw status verbose
echo "=== TCP listen public ==="
ss -tlnp
echo "=== UDP listen ==="
ss -ulnp
echo "=== docker ==="
docker ps --format 'table {{.Names}}\t{{.Ports}}\t{{.Status}}'
echo "=== ssh ==="
sshd -T 2>/dev/null | grep -E 'passwordauthentication|permitrootlogin|pubkeyauthentication|port ' || true
echo "=== nginx ==="
nginx -t 2>&1 | tail -3
curl -k -sI https://127.0.0.1/login | head -8
echo DONE
