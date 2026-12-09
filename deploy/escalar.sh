#!/usr/bin/env bash
# =============================================================================
# Escala (o reduce) las replicas de un servicio del stack.
# Demuestra la escalabilidad horizontal de Docker Swarm (IE17).
#
#   sudo bash deploy/escalar.sh <servicio> <n_replicas>
#
# Ejemplos:
#   sudo bash deploy/escalar.sh gateway 5
#   sudo bash deploy/escalar.sh mascotas 4
# =============================================================================
set -euo pipefail

STACK_NAME="${STACK_NAME:-mascotas}"

if [ "$#" -lt 2 ]; then
  echo "Uso: sudo bash deploy/escalar.sh <servicio> <n_replicas>"
  echo "Servicios: eureka-server gateway usuarios mascotas salud citas recordatorios"
  exit 1
fi

SERVICIO="$1"
REPLICAS="$2"

echo "Escalando ${STACK_NAME}_${SERVICIO} a ${REPLICAS} replicas..."
docker service scale "${STACK_NAME}_${SERVICIO}=${REPLICAS}"

echo
docker service ps "${STACK_NAME}_${SERVICIO}" --no-trunc
echo
docker stack services "${STACK_NAME}"
