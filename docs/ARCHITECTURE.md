# Архитектура

Секреты сюда не писать — только `SECRETS.local.md`.

## Схема

```mermaid
flowchart LR
  Clients[Clients_Amnezia] -->|UDP_443| AWG[amnezia-awg2_host_net]
  AWG --> World[Internet]
  Clients -->|split_tunnel| RU[RU_direct]
  Admin[Admin_browser] -->|HTTPS_443_allowlist| Nginx[nginx]
  Nginx -->|127.0.0.1_8082| Panel[amneziavpnphp]
  Panel -->|deploy_key_optional| Host[EU_host]
  Host --> AWG
  Frankfurt[77.91.86.84] -->|spare| Leave[Leave_running]
```

## На EU (`77.239.102.163`)

| Компонент | Роль |
|---|---|
| nginx | HTTPS self-signed → панель; IP allowlist |
| `amnezia-panel-web` | UI, `127.0.0.1:8082` |
| `amnezia-panel-db` | MySQL, `127.0.0.1:3309` |
| `amnezia-awg2` | AWG2 host network, `awg0`, UDP **443** |

| Параметр | Значение |
|---|---|
| Образ VPN | `amneziavpn/amneziawg-go` (не panel AWG1) |
| UI name | AMNWGEU |
| Подсеть | `10.8.1.0/24` |
| VPN Endpoint | `:443/udp` (напрямую в контейнер) |
| Панель | `https://77.239.102.163` (TCP только allowlist) |
| UFW | `22/tcp`, allowlist `80/443/tcp`, `443/udp` |

## Клиенты

1. Создавать через `add-awg2-client.sh` (или вручную peer в `awg0.conf`).
2. В конфиге обязательны Jc/Jmin/Jmax, S1–S4, H1–H4 и актуальный server PublicKey.
3. Не шарить один `.conf`.
4. Amnezia ≥ 4.8.12.7; split-tunnel для РФ — на устройстве.

Установка: [SETUP_FROM_SCRATCH.md](SETUP_FROM_SCRATCH.md).
