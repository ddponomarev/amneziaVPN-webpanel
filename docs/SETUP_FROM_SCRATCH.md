# Установка с нуля (новый EU VPS)

Секреты только в `SECRETS.local.md` (не в git).  
Текущий стенд: [SETUP.md](SETUP.md). Схема: [ARCHITECTURE.md](ARCHITECTURE.md).

## Что получится

| Компонент | Где |
|---|---|
| `amnezia-panel-web` | PHP UI, `127.0.0.1:8082` |
| `amnezia-panel-db` | MySQL, `127.0.0.1:3309` |
| `amnezia-panel-dind` | Docker-in-Docker (можно не использовать для VPN) |
| nginx | HTTPS self-signed → панель; allowlist IP |
| `amnezia-awg2` | Настоящий AmneziaWG 2.0, **host network**, UDP/443, `awg0` |

- РФ: split-tunnel в приложении Amnezia  
- **Не** ставить `amneziawg-installer`  
- **Не** Deploy AWG из панели (образ AWG1) — только `install-awg2.sh`

## Скрипты

| Скрипт | Когда |
|---|---|
| `bootstrap-eu.ps1` | Залить всё на `/root/` |
| `harden-ssh.sh` | Сразу после первого входа |
| `install-docker.sh` | Если Docker нет |
| `setup-panel.sh` / `verify-panel.sh` / `post-panel-setup.sh` | Панель |
| `setup-nginx-panel.sh` | HTTPS на IP |
| `panel-ip-allowlist.sh` | TCP 80/443 только с ваших IP |
| `setup_ufw.sh` | SSH + VPN UDP (`VPN_PORT=443`) |
| `install-awg2.sh` | Поднять AWG2 |
| `add-awg2-client.sh` | Новый клиент (1 устройство = 1 conf) |
| `ensure-awg-up.sh` | После ребута / если awg0 упал |
| `backup-create.sh` / `install-backup-cron.sh` / `backup-pull.ps1` | Бэкапы |
| `security_audit.sh` | Проверка |

---

## 0. Windows

1. Ключ: `%USERPROFILE%\.ssh\id_ed25519` (+ `.pub` на VPS).
2. `SECRETS.local.example.md` → `SECRETS.local.md`.
3. В git не коммитить: секреты, `backups/`, `*.conf`.

---

## 1. VPS + скрипты

Ubuntu **24.04**, публичный IPv4, ≥2 GB RAM (лучше 4).

```powershell
cd "c:\Users\user_den\Amnezia VPN"
.\scripts\bootstrap-eu.ps1 -HostIp NEW_EU_IP
```

На сервере:

```bash
bash /root/harden-ssh.sh
bash /root/install-docker.sh
VPN_PORT=443 bash /root/setup_ufw.sh
```

Проверить второй SSH-сессией, что ключ пускает, **до** выхода из первой.  
IP записать в `SECRETS.local.md`.

---

## 2. Панель

```bash
cd /root
git clone https://github.com/infosave2007/amneziavpnphp.git
bash /root/setup-panel.sh
cd /root/amneziavpnphp && docker compose up -d --build
bash /root/verify-panel.sh
bash /root/post-panel-setup.sh
```

Логин: `cat /root/amneziavpnphp/CREDENTIALS.txt` → в `SECRETS.local.md`.

Туннель с Windows (если nginx ещё нет):

```powershell
ssh -i $env:USERPROFILE\.ssh\id_ed25519 -L 8082:127.0.0.1:8082 root@NEW_EU_IP
# http://127.0.0.1:8082
```

В UI Add Server: приватный ключ `panel_deploy_ed25519`, user `root`, host = IP VPS.  
Панель для учёта клиентов можно использовать; **VPN деплоить только скриптом**.

---

## 3. nginx + allowlist панели

```bash
PUBLIC_IP=NEW_EU_IP bash /root/setup-nginx-panel.sh
PANEL_ALLOW_IPS="YOUR.IP.1 YOUR.IP.2" bash /root/panel-ip-allowlist.sh
```

Открывает `https://NEW_EU_IP` (Accept certificate).  
С других IP TCP 80/443 закрыты; VPN UDP/443 остаётся публичным.

---

## 4. VPN AmneziaWG 2.0

```bash
PUBLIC_IP=NEW_EU_IP bash /root/install-awg2.sh
bash /root/ensure-awg-up.sh
docker exec amnezia-awg2 awg show
```

Первый клиент:

```bash
bash /root/add-awg2-client.sh phone1
# конфиг: /root/phone1.conf — скачать на ПК (scp), импорт в Amnezia ≥ 4.8
```

Проверка: `awg show` → latest handshake и transfer ≠ 0.

---

## 5. Бэкапы

```bash
bash /root/backup-create.sh
bash /root/install-backup-cron.sh
```

```powershell
.\scripts\backup-pull.ps1 -HostIp NEW_EU_IP
```

В архиве: MySQL, `awg0.conf`, keys, `.env`, credentials, nginx allowlist.  
Локально только в `backups/` (gitignore).

---

## Чеклист

- [ ] SSH только ключ  
- [ ] Docker + панель up  
- [ ] CREDENTIALS в `SECRETS.local.md`  
- [ ] nginx HTTPS + allowlist  
- [ ] `install-awg2.sh`, `awg show` ок  
- [ ] Тестовый клиент с handshake  
- [ ] Cron бэкапа + `backup-pull.ps1`  

## Не делать

- Не ставить `amneziawg-installer`  
- Не Deploy AWG из панели  
- Не шарить один `.conf` на два устройства  
- Не коммитить секреты / бэкапы / conf  
