# Шаблон → скопировать в SECRETS.local.md и заполнить (файл в gitignore)

## EU VPS
- IP: `REPLACE_ME`
- SSH: `root` + ключ `%USERPROFILE%\.ssh\id_ed25519`

```powershell
ssh -i $env:USERPROFILE\.ssh\id_ed25519 root@REPLACE_ME
ssh -i $env:USERPROFILE\.ssh\id_ed25519 -L 8082:127.0.0.1:8082 root@REPLACE_ME
```

## Панель
- URL: https://REPLACE_ME (nginx self-signed; Accept в браузере)
- Запасной туннель: http://127.0.0.1:8082
- Email / Password: из `/root/amneziavpnphp/CREDENTIALS.txt`
- Allowlist TCP 80/443: ваши IP (скрипт `panel-ip-allowlist.sh`, env `PANEL_ALLOW_IPS`)

## MySQL
- Database / user / passwords: из `/root/amneziavpnphp/.env`
- Publish: только `127.0.0.1:3309`

## VPN
- Container: `amnezia-awg2`
- Image stack: `amneziawg-go`, host network, interface `awg0`
- UDP: `443` (публичный Endpoint)
- Subnet: `10.8.1.0/24`
- Clients: `bash /root/add-awg2-client.sh name` → `/root/name.conf` (не в git)
- UFW: `22/tcp`, allowlist panel TCP, `443/udp`

## Бэкапы
- Сервер: `/root/backups/amnezia_*.tar.gz`
- Локально: `backups/` (gitignore)
- Скачать: `.\scripts\backup-pull.ps1 -HostIp REPLACE_ME`
