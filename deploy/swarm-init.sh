#!/usr/bin/env bash
# =============================================================================
# Inicializa el nodo manager del cluster Docker Swarm.
# Ejecutar EN LA INSTANCIA EC2 MANAGER (la que ya existe: t2.large "8GB").
#
#   sudo bash deploy/swarm-init.sh
# =============================================================================
set -euo pipefail

MANAGER_IP="${1:-$(hostname -I | awk '{print $1}')}"

echo "== Docker version =="
docker version --format '{{.Server.Version}}' || {
  echo "Docker no esta instalado. Instalando..."
  curl -fsSL https://get.docker.com | sh
}

if docker info 2>/dev/null | grep -q "Swarm: active"; then
  echo "El nodo ya es parte de un Swarm."
else
  echo "Inicializando Swarm en ${MANAGER_IP} ..."
  docker swarm init --advertise-addr "${MANAGER_IP}"
fi

echo
echo "== Token para unir WORKERS (guardalo) =="
docker swarm join-token worker

echo
echo "== Token para unir MANAGERS =="
docker swarm join-token manager

echo
echo "== Estado del cluster =="
docker node ls
