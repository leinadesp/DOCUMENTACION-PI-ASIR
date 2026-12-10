#!/usr/bin/env bash
# restore-trilium.sh - Restaura una copia de seguridad de Trilium.
# Uso: sudo bash restore-trilium.sh /stacks/trilium/backups/trilium-data_YYYY-MM-DD_HHMM.tar.gz
set -euo pipefail

[ $# -eq 1 ] && [ -f "$1" ] || { echo "Uso: $0 <fichero.tar.gz>"; exit 1; }
STACK=/stacks/trilium

cd "$STACK"
docker compose stop trilium
mv trilium-data "trilium-data.antes_$(date +%F_%H%M)"
tar -xzf "$1" -C "$STACK"
chown -R 1000:1000 "$STACK/trilium-data"
docker compose start trilium
docker compose ps
