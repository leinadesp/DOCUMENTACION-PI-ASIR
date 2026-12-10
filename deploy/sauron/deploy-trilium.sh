#!/usr/bin/env bash
# deploy-trilium.sh - Despliega Trilium en sauron en /stacks/trilium (detras de NPM).
# Uso: sudo bash deploy-trilium.sh   (ejecutar desde la carpeta donde esta compose.yaml)
set -euo pipefail

STACK=/stacks/trilium
SRC_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "[1/5] Comprobando Docker y la red 'proxy'..."
docker --version
docker compose version
docker network ls --format '{{.Name}}' | grep -qx proxy \
  || { echo "ERROR: no existe la red externa 'proxy' (la crea el stack de NPM)."; exit 1; }

echo "[2/5] Creando $STACK..."
mkdir -p "$STACK/trilium-data"
if [ ! -f "$STACK/compose.yaml" ]; then
  cp "$SRC_DIR/compose.yaml" "$STACK/compose.yaml"
else
  echo "      compose.yaml ya existe, no se sobrescribe."
fi
chown -R 1000:1000 "$STACK/trilium-data"

echo "[3/5] Validando el fichero compose..."
cd "$STACK"
docker compose config >/dev/null && echo "      OK"

echo "[4/5] Levantando el stack..."
docker compose up -d

echo "[5/5] Estado:"
docker compose ps
docker compose logs --tail 15 trilium
echo
echo "Siguiente paso: crear el Proxy Host en NPM (trilium.trixieando.es -> http://trilium:8080, Websockets ON, SSL Let's Encrypt)."
