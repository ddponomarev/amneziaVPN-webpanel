# Amnezia VPN — EU + панель

Один VPS в EU. VPN: **настоящий AmneziaWG 2.0** (`amneziawg-go`, host network, UDP/443).  
Управление: [amneziavpnphp](https://github.com/infosave2007/amneziavpnphp) за nginx (self-signed HTTPS).  
РФ — split-tunnel в приложении Amnezia.

## Документы

| Файл | Зачем |
|---|---|
| [docs/SETUP_FROM_SCRATCH.md](docs/SETUP_FROM_SCRATCH.md) | Установка с нуля |
| [docs/SETUP.md](docs/SETUP.md) | Текущий стенд |
| [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) | Схема |
| `SECRETS.local.md` | Пароли (**не в git**) |

## Быстрый доступ

```text
Панель: https://77.239.102.163  (Accept self-signed; только allowlist IP)
```

```powershell
ssh -i $env:USERPROFILE\.ssh\id_ed25519 root@77.239.102.163
.\scripts\backup-pull.ps1
```

## Скрипты (всё нужное для установки и эксплуатации)

| Скрипт | Назначение |
|---|---|
| `bootstrap-eu.ps1` | Залить скрипты на VPS |
| `harden-ssh.sh` / `install-docker.sh` / `wipe-host.sh` | База хоста |
| `setup-panel.sh` / `verify-panel.sh` / `post-panel-setup.sh` | Панель |
| `setup-nginx-panel.sh` / `panel-ip-allowlist.sh` | HTTPS + allowlist панели |
| `install-awg2.sh` / `add-awg2-client.sh` / `ensure-awg-up.sh` | VPN AWG2 |
| `setup_ufw.sh` | UFW (SSH + VPN UDP) |
| `backup-create.sh` / `backup-pull.ps1` / `install-backup-cron.sh` | Бэкапы |
| `security_audit.sh` | Быстрая проверка безопасности |

## Важно

- **Не** ставить `amneziawg-installer` на этот хост.
- **Не** Deploy AmneziaWG из панели (слабый AWG1-образ) — только `install-awg2.sh`.
- Один peer = одно устройство; конфиг с **S3/S4** и актуальным server pubkey.
- В git не попадают: `SECRETS.local.md`, `backups/`, `*.conf`, ключи, `.env`.
