#!/bin/bash
# Harden SSH: key-only auth. Run on fresh Ubuntu VPS as root.
set -euo pipefail

mkdir -p /root/.ssh
chmod 700 /root/.ssh
touch /root/.ssh/authorized_keys
chmod 600 /root/.ssh/authorized_keys

if [[ ! -s /root/.ssh/authorized_keys ]]; then
  echo "ERROR: /root/.ssh/authorized_keys is empty. Add your public key BEFORE disabling passwords."
  exit 1
fi

SSHD_DROPIN=/etc/ssh/sshd_config.d/99-amnezia-harden.conf
cat > "$SSHD_DROPIN" <<'EOF'
PasswordAuthentication no
KbdInteractiveAuthentication no
ChallengeResponseAuthentication no
PubkeyAuthentication yes
PermitRootLogin prohibit-password
EOF

# cloud-init sometimes re-enables passwords
if [[ -f /etc/ssh/sshd_config.d/50-cloud-init.conf ]]; then
  sed -i 's/^PasswordAuthentication.*/PasswordAuthentication no/' /etc/ssh/sshd_config.d/50-cloud-init.conf || true
fi

sshd -t
systemctl reload ssh 2>/dev/null || systemctl reload sshd

echo "SSH hardened (PasswordAuthentication no)."
echo "Open a SECOND ssh session with your key before closing this one."
