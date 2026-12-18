# Conector MCP: Claude con Trilium y Obsidian

Esta página explica cómo unir la documentación del proyecto (Trilium y Obsidian) con una IA, con y sin MCP. El detalle paso a paso y las capturas están en el documento "Anexo PI-1. IA al sistema de documentación".

## Vías

| Herramienta | Con MCP | Sin MCP |
|---|---|---|
| Trilium | Servidor `triliumnext-mcp` (usa la API ETAPI) | Llamadas a ETAPI con PowerShell o curl; exportar o copiar y pegar |
| Obsidian | Servidor `filesystem` sobre la carpeta de la bóveda, o el servidor MCP del plugin Local REST API with MCP (con el puente `mcp-remote`) | Bóveda sincronizada con GitHub; archivos adjuntos |

## Requisitos

- Claude Desktop y Node.js (probado con v22.14.0).
- Para Trilium: un token ETAPI (Opciones → ETAPI → Crear nuevo token ETAPI).
- Copia de seguridad de la bitácora antes de dar permisos de escritura.

## Configuración con MCP

Ajustes → Aplicación de escritorio → Extensiones → Servidores MCP locales → Editar configuración. Se añade el bloque `mcpServers` de `deploy/mcp/claude_desktop_config.ejemplo.json`, con el token real solo en el portátil. Después hay que cerrar Claude Desktop del todo y abrirlo de nuevo.

- `PERMISSIONS`: `READ` solo lee; `READ;WRITE` también crea y edita notas.
- El último argumento del servidor `filesystem` es la carpeta a la que se le da acceso.

## Uso con MCP

Se le pide a Claude, por ejemplo: "Usa el conector de Trilium para buscar la nota ADR-005 y resumirla", o "Usa el conector obsidian para listar los archivos de C:\PI y leer el README".

## Sin MCP: la API ETAPI desde PowerShell

Ver `SCRIPTS/02_sin_MCP/trilium_etapi_sin_mcp.ps1` (información de la aplicación, búsqueda y creación de notas). El token se pide con `Read-Host -AsSecureString` y no se escribe en ningún archivo.

## Pruebas realizadas

| Prueba | Resultado |
|---|---|
| Trilium con MCP: lectura (resumen del ADR-005) | Correcta (17/12/2026) |
| Trilium con MCP: escritura (nota de acta) | Correcta (17/12/2026) |
| Obsidian con MCP: lectura de la bóveda | Correcta (18/12/2026) |
| Obsidian con MCP: escritura de `prueba-mcp.md` y push a GitHub | Correcta (18/12/2026) |
| Trilium sin MCP: ETAPI `app-info` y búsqueda desde PowerShell | Correcta (18/12/2026) |
| Obsidian con el plugin Local REST API with MCP: lectura de la bóveda | Correcta (18/12/2026) |
| Obsidian con el plugin: crear una nota y añadirle texto | Correcta (18/12/2026) |
| Trilium sin MCP: crear una nota con ETAPI desde PowerShell | Correcta (18/12/2026) |

## Plugin Local REST API with MCP

Se instala desde Ajustes → Complementos de la comunidad. Su servidor MCP está en `https://127.0.0.1:27124/mcp/` y se conecta con `mcp-remote`: ver `SCRIPTS/01_configuracion_MCP/`. Obsidian debe estar abierto. El certificado es autofirmado: la plantilla usa `NODE_TLS_REJECT_UNAUTHORIZED=0` solo para 127.0.0.1.

## Seguridad

- El token de ETAPI es un secreto: no va al repositorio ni a capturas.
- El token no pasa por el segundo factor (TOTP): se protege como una contraseña.
- La clave de API del plugin de Obsidian se trata igual que el token de Trilium.
- Permisos `READ` salvo cuando se escribe; un token por uso; revocarlo cuando no haga falta.

## Limitaciones

- Solo funciona en Claude Desktop con Node.js, no en la web ni en el móvil.
- Depende de que el servidor sauron esté en marcha.
- El servidor `filesystem` de esta instalación no modifica archivos existentes: "was replaced while it was being opened". Solución: mover el original a una carpeta fuera del repositorio y escribir un archivo nuevo.

## Problemas frecuentes

| Problema | Solución |
|---|---|
| El servidor no aparece en ejecución | Revisar el JSON (comas, barras dobles en rutas) y reiniciar Claude Desktop del todo |
| `npx` no se reconoce | Instalar Node.js |
| Error 401 al llamar a ETAPI | Token incorrecto o revocado |
