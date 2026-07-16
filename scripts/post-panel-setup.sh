#!/bin/bash
# Deploy key for panel + .env perms. Run after setup-panel.sh / compose up.
set -euo pipefail

chmod 644 /root/amneziavpnphp/.env || true

if [[ ! -f /root/amneziavpnphp/panel_deploy_ed25519 ]]; then
  ssh-keygen -t ed25519 -f /root/amneziavpnphp/panel_deploy_ed25519 -N ""
fi
PUB=$(cat /root/amneziavpnphp/panel_deploy_ed25519.pub)
grep -qxF "$PUB" /root/.ssh/authorized_keys || echo "$PUB" >> /root/.ssh/authorized_keys
chmod 600 /root/.ssh/authorized_keys /root/amneziavpnphp/panel_deploy_ed25519

# Prefer AWG2 real stack — do not deploy weak AWG1 from panel UI.
echo "OK deploy key ready"
echo "Use: PUBLIC_IP=... bash /root/install-awg2.sh"
echo "Do NOT Deploy AmneziaWG from panel (uses weak AWG1 image)."
