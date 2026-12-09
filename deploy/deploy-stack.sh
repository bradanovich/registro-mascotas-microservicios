#!/usr/bin/env bash
# =============================================================================
# Construye (opcional), publica las imagenes y despliega el stack en Swarm.
# Ejecutar EN EL NODO MANAGER.
#
#   sudo bash deploy/deploy-stack.sh            # solo deploy
#   BUILD=1 sudo -E bash deploy/deploy-stack.sh # build + push + deploy
# =============================================================================
set -euo pipefail

STACK_NAME="${STACK_NAME:-mascotas}"
REGISTRY="${REGISTRY:-registro-mascotas}"
TAG="${TAG:-latest}"
SERVICES=(eureka-server gateway usuarios mascotas salud citas recordatorios)
HERE="$(cd "$(dirname "$0")/.." && pwd)"
STACK_FILE="${STACK_FILE:-deploy/docker-stack.yml}"

if ! docker info 2>/dev/null | grep -q "Swarm: active"; then
  echo "Este nodo no es parte de un Swarm. Ejecuta primero deploy/swarm-init.sh"
  exit 1
fi

# Cargar variables (.env)
if [ -f "${HERE}/deploy/.env" ]; then
  set -a; # shellcheck disable=SC1091
  . "${HERE}/deploy/.env"; set +a
fi

if [ "${BUILD:-0}" = "1" ]; then
  echo "== Construyendo imagenes =="
  for svc in "${SERVICES[@]}"; do
    echo " -> ${svc}"
    docker build -t "${REGISTRY}/${svc}:${TAG}" "${HERE}/${svc}"
  done
  echo "== Publicando imagenes (docker push) =="
  for svc in "${SERVICES[@]}"; do
    docker push "${REGISTRY}/${svc}:${TAG}" || echo "ADVERTENCIA: no se pudo hacer push de ${svc}"
  done
fi

echo "== Desplegando stack ${STACK_NAME} (${STACK_FILE}) =="
docker stack deploy -c "${HERE}/${STACK_FILE}" "${STACK_NAME}" --with-registry-auth

echo "== Servicios =="
docker stack services "${STACK_NAME}"
echo
echo "== Nodos =="
docker node ls
