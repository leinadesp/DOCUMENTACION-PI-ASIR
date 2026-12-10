#!/usr/bin/env bash
# trilium-docker-run.sh - Mismo contenedor que compose.yaml, con un unico docker run.
# (Solo para pruebas; el despliegue definitivo es con Compose.)
set -euo pipefail

docker run -d --name trilium \
  --restart unless-stopped \
  --network proxy \
  -e TRILIUM_DATA_DIR=/home/node/trilium-data \
  -v /stacks/trilium/trilium-data:/home/node/trilium-data \
  triliumnext/trilium:latest
