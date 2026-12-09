#!/usr/bin/env bash
# =============================================================================
# Une la maquina actual como WORKER al cluster Swarm.
# Ejecutar EN EL NODO WORKER.
#
#   sudo bash deploy/swarm-join-worker.sh <IP_MANAGER> <TOKEN_WORKER>
#
# El token se obtiene en el manager con:  docker swarm join-token worker
# =============================================================================
set -euo pipefail

if [ "$#" -lt 2 ]; then
  echo "Uso: sudo bash deploy/swarm-join-worker.sh <IP_MANAGER> <TOKEN_WORKER>"
  exit 1
fi

MANAGER_IP="$1"
TOKEN="$2"

command -v docker >/dev/null 2>&1 || { echo "Instalando Docker..."; curl -fsSL https://get.docker.com | sh; }

echo "Uniendo worker al manager ${MANAGER_IP} ..."
docker swarm join --token "${TOKEN}" "${MANAGER_IP}:2377"

echo "Listo. Verifica desde el manager con: docker node ls"
