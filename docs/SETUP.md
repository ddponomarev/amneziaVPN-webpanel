# Текущий стенд

Секреты — `SECRETS.local.md`.  
**С нуля:** [SETUP_FROM_SCRATCH.md](SETUP_FROM_SCRATCH.md).

## Доступ

```text
https://77.239.102.163
```

Self-signed TLS; TCP 80/443 только с allowlist IP (см. `SECRETS.local.md`).  
VPN UDP/443 открыт для всех клиентов.

Запасной туннель к панели:

```powershell
ssh -i $env:USERPROFILE\.ssh\id_ed25519 -L 8082:127.0.0.1:8082 root@77.239.102.163
# http://127.0.0.1:8082
```

## Операции

```powershell
.\scripts\backup-pull.ps1
.\scripts\bootstrap-eu.ps1 -HostIp 77.239.102.163
```

На сервере:

```bash
bash /root/ensure-awg-up.sh
VPN_PORT=443 bash /root/setup_ufw.sh
bash /root/panel-ip-allowlist.sh
bash /root/add-awg2-client.sh phone2
```

## Факты стенда

| | |
|---|---|
| VPN | `amnezia-awg2`, host network, интерфейс `awg0`, UDP **443** |
| Образ | `amneziavpn/amneziawg-go` (настоящий AWG2, есть S3/S4) |
| Панель | nginx → `127.0.0.1:8082` |
| Подсеть | `10.8.1.0/24` |
| UI name | AMNWGEU |
| Spare | `77.91.86.84` (Frankfurt, не трогать без нужды) |
