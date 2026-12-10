#!/usr/bin/env bash
# backup-trilium.sh - Copia de seguridad de los datos de Trilium (para el servicio unos segundos).
# Uso: sudo bash backup-trilium.sh
set -euo pipefail

STACK=/stacks/trilium
DEST="$STACK/backups"
FECHA="$(date +%F_%H%M)"

mkdir -p "$DEST"
cd "$STACK"
docker compose stop trilium
tar -czf "$DEST/trilium-data_$FECHA.tar.gz" -C "$STACK" trilium-data
docker compose start trilium
echo "Copia creada: $DEST/trilium-data_$FECHA.tar.gz"
ls -lh "$DEST" | tail -5
