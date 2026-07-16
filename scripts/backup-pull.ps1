# Pull latest (or named) backup from EU VPS into project\backups\
# Usage:
#   .\scripts\backup-pull.ps1
#   .\scripts\backup-pull.ps1 -RemoteTar /root/backups/amnezia_YYYYMMDD_HHMMSS.tar.gz

param(
    [string]$HostIp = "77.239.102.163",
    [string]$Key = "$env:USERPROFILE\.ssh\id_ed25519",
    [string]$RemoteTar = ""
)

$ErrorActionPreference = "Stop"
$ProjectRoot = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)
$LocalDir = Join-Path $ProjectRoot "backups"
New-Item -ItemType Directory -Force -Path $LocalDir | Out-Null

$ssh = @("-o", "BatchMode=yes", "-o", "ConnectTimeout=20", "-i", $Key, "root@$HostIp")

Write-Host "Creating backup on server..."
& ssh.exe @ssh "bash /root/backup-create.sh"
if ($LASTEXITCODE -ne 0) { throw "Remote backup failed" }

if (-not $RemoteTar) {
    $RemoteTar = (& ssh.exe @ssh "ls -1t /root/backups/amnezia_*.tar.gz | head -1").Trim()
}
if (-not $RemoteTar) { throw "No remote backup found" }

$Name = Split-Path -Leaf $RemoteTar
$LocalTar = Join-Path $LocalDir $Name

Write-Host "Downloading $RemoteTar -> $LocalTar"
& scp.exe -o BatchMode=yes -i $Key "root@${HostIp}:$RemoteTar" $LocalTar
if ($LASTEXITCODE -ne 0) { throw "scp failed" }

# Extract for convenience
$ExtractDir = Join-Path $LocalDir ($Name -replace '\.tar\.gz$', '')
New-Item -ItemType Directory -Force -Path $ExtractDir | Out-Null
tar -xzf $LocalTar -C $LocalDir
Write-Host "OK: $LocalTar"
Write-Host "Extracted under: $LocalDir"
Get-ChildItem $LocalDir | Sort-Object LastWriteTime -Descending | Select-Object -First 8 | Format-Table Name, Length, LastWriteTime
