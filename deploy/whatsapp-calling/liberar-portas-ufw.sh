#!/usr/bin/env bash
set -euo pipefail

if [[ "${EUID}" -ne 0 ]]; then
  echo "Este script precisa ser executado como root." >&2
  exit 1
fi

if ! command -v ufw >/dev/null 2>&1; then
  echo "ufw não está instalado." >&2
  exit 1
fi

# O Rails alcança o conector nesta máquina, então 8090/tcp permanece fechada.
ufw allow 443/tcp comment 'Traefik HTTPS/WSS'
ufw allow 7880/tcp comment 'LiveKit sinalização'
ufw allow 7881/tcp comment 'LiveKit ICE TCP'
ufw allow 50000:50100/udp comment 'LiveKit mídia'
ufw allow 40000:40100/udp comment 'Conector, mídia WhatsApp'

ufw status numbered
