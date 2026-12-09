#!/usr/bin/env bash
# =============================================================================
# Prueba de carga sencilla contra el API Gateway para evidenciar la
# distribucion de peticiones entre replicas del servicio (escalabilidad IE17).
#
#   sudo bash deploy/load-test.sh [URL] [TOTAL] [CONCURRENCIA]
#
# Ejemplo:
#   sudo bash deploy/load-test.sh http://localhost:8080/mascotas-app/mascotas 2000 50
# =============================================================================
set -euo pipefail

URL="${1:-http://localhost:8080/mascotas-app/mascotas}"
TOTAL="${2:-1000}"
CONC="${3:-40}"

echo "URL=${URL}  Total=${TOTAL}  Concurrencia=${CONC}"

if command -v hey >/dev/null 2>&1; then
  hey -n "${TOTAL}" -c "${CONC}" "${URL}"
elif command -v ab >/dev/null 2>&1; then
  ab -n "${TOTAL}" -c "${CONC}" "${URL}"
else
  echo "No hay 'hey' ni 'ab'. Usando curl en paralelo..."
  seq 1 "${TOTAL}" | xargs -P "${CONC}" -I{} curl -s -o /dev/null -w "%{http_code}\n" "${URL}" \
    | sort | uniq -c
fi

echo
echo "== Distribucion de tareas por nodo =="
docker stack services mascotas
docker service ps mascotas_gateway --format 'table {{.Name}}\t{{.Node}}\t{{.CurrentState}}' | head -20
