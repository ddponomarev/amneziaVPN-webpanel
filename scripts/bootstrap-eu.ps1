# Upload install/ops scripts to EU VPS.
# Usage: .\scripts\bootstrap-eu.ps1 -HostIp 77.239.102.163

param(
    [Parameter(Mandatory = $true)][string]$HostIp,
    [string]$Key = "$env:USERPROFILE\.ssh\id_ed25519"
)

$ErrorActionPreference = "Stop"
$ScriptsDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$scp = "$env:SystemRoot\System32\OpenSSH\scp.exe"
$ssh = "$env:SystemRoot\System32\OpenSSH\ssh.exe"

$files = @(
    "harden-ssh.sh",
    "install-docker.sh",
    "wipe-host.sh",
    "setup-panel.sh",
    "verify-panel.sh",
    "setup-nginx-panel.sh",
    "panel-ip-allowlist.sh",
    "setup_ufw.sh",
    "install-awg2.sh",
    "add-awg2-client.sh",
    "ensure-awg-up.sh",
    "backup-create.sh",
    "install-backup-cron.sh",
    "security_audit.sh",
    "post-panel-setup.sh"
)

Write-Host "Uploading scripts to root@$HostIp ..."
foreach ($f in $files) {
    $src = Join-Path $ScriptsDir $f
    if (-not (Test-Path $src)) { throw "Missing $src" }
    & $scp -o BatchMode=yes -i $Key $src "root@${HostIp}:/root/$f"
    if ($LASTEXITCODE -ne 0) { throw "scp failed for $f" }
}

& $ssh -o BatchMode=yes -i $Key "root@$HostIp" "sed -i 's/\r$//' /root/*.sh; chmod +x /root/*.sh; ls -l /root/*.sh"
if ($LASTEXITCODE -ne 0) { throw "remote chmod failed" }

Write-Host @"

OK. See docs/SETUP_FROM_SCRATCH.md

  bash /root/harden-ssh.sh
  bash /root/install-docker.sh
  VPN_PORT=443 bash /root/setup_ufw.sh
  git clone https://github.com/infosave2007/amneziavpnphp.git /root/amneziavpnphp
  bash /root/setup-panel.sh && cd /root/amneziavpnphp && docker compose up -d --build
  bash /root/verify-panel.sh
  bash /root/post-panel-setup.sh
  PUBLIC_IP=$HostIp bash /root/setup-nginx-panel.sh
  bash /root/panel-ip-allowlist.sh
  PUBLIC_IP=$HostIp bash /root/install-awg2.sh
  bash /root/add-awg2-client.sh phone1
  bash /root/install-backup-cron.sh

"@
