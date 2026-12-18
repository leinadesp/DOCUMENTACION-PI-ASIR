# Documentación del proyecto

Documentación técnica del despliegue de un entorno de gestión del conocimiento (PKM) con **Trilium Notes** y **Obsidian**, realizada para la práctica PI-1 del Proyecto Intermodular (2º ASIR) con la filosofía *Docs as Code*.

## Qué se documenta
Un portátil con Windows 11 que ejecuta:
- **Trilium Notes** en un contenedor Docker (Docker Desktop con WSL 2), usado como bitácora del proyecto.
- **Obsidian** sobre este repositorio, sincronizado con GitHub mediante el plugin Git.

Además, Trilium está desplegado en un servidor online, **sauron** (VPS Debian 13), detrás de Nginx Proxy Manager con HTTPS en `https://trilium.trixieando.es`.

Una IA (Claude) puede leer y escribir en la bitácora de Trilium y en la bóveda de Obsidian mediante conectores MCP (ver [mcp.md](mcp.md)).

## Índice

| Documento | Para quién | Contenido |
|---|---|---|
| [architecture.md](architecture.md) | Quien necesite entender cómo está montado | Componentes, diagramas Mermaid, persistencia y decisiones |
| [deployment.md](deployment.md) | Administrador que quiera replicar el despliegue | Guía paso a paso desde cero, con comandos comprobados |
| [user_manual.md](user_manual.md) | Usuario del día a día | Cómo usar y operar el entorno y qué hacer si falla algo |
| [mcp.md](mcp.md) | Quien quiera conectar una IA con Trilium y Obsidian | Configuración del conector MCP, vías con y sin MCP, pruebas y seguridad |

## Tecnologías

| Componente | Versión usada |
|---|---|
| Windows 11 con WSL 2 | WSL 3.0.5, Ubuntu |
| Docker Desktop | 4.99.0 (Docker 29.9.3, Compose v5.7.0) |
| Trilium Notes | Imagen `triliumnext/trilium:latest` |
| Servidor sauron | Debian 13, Docker 29.10.0, Compose v5.7.1 |
| Nginx Proxy Manager | Proxy inverso con certificados de Let's Encrypt |
| Git para Windows | 2.53.0 |
| Obsidian | 1.15.1, con el plugin Git 2.43.0 |
| Node.js (conector MCP) | v22.14.0 |

## Cómo se organiza este repositorio
- `docs/`: esta documentación, escrita en Markdown con diagramas Mermaid.
- `deploy/sauron/`: archivos y scripts del despliegue de Trilium en el servidor (`compose.yaml`, `deploy-trilium.sh`, `backup-trilium.sh`, `restore-trilium.sh`, `trilium-docker-run.sh`).
- `deploy/mcp/`: plantilla de configuración del conector MCP (sin token).
- Las decisiones (ADR), el registro de errores, las actas y el reparto de roles se llevan en la bitácora de Trilium. Su resumen está en `architecture.md`.

## Autoría
Daniel Castilla Pérez, 2º CFGS ASIR, IES Politécnico Jesús Marín.
