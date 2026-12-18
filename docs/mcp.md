# Conector MCP: Claude con Trilium y Obsidian

**Dirigido a:** quien quiera que una IA lea y escriba en la bitácora de Trilium y en la bóveda de Obsidian. Ampliación del 17/12/2026 de la práctica PI-1.

**MCP** (Model Context Protocol) es un protocolo abierto que permite a un asistente de IA usar herramientas externas. Un **servidor MCP** expone esas herramientas y un **cliente MCP** (aquí, Claude Desktop) las invoca cuando el usuario se lo pide.

## Vías para unir las herramientas con una IA

| Herramienta | Con MCP | Sin MCP | Estado |
|---|---|---|---|
| Trilium | `triliumnext-mcp` por la API ETAPI | Comandos con la API ETAPI desde PowerShell o curl; exportar a Markdown; copiar y pegar | MCP probado el 17/12/2026 (lectura y escritura). ETAPI desde PowerShell probada el 18/12/2026 (información de la aplicación y búsqueda) |
| Obsidian | Servidor `filesystem` sobre la carpeta de la bóveda, o `mcp-obsidian` con el plugin Local REST API | La bóveda es una carpeta Markdown sincronizada con GitHub: la IA lee el repositorio o se adjuntan archivos | `filesystem` probado el 18/12/2026 (lectura y escritura). El resto, sin probar |

El MCP integrado de Trilium (versión 0.103.0 o superior) solo es accesible desde localhost, por lo que no sirve para la instancia de sauron, que está detrás de Nginx Proxy Manager (ADR-006).

## Requisitos
- Claude Desktop y Node.js (se usó v22.14.0) en el portátil.
- Acceso a `https://trilium.trixieando.es`.
- Una copia de seguridad reciente de Trilium: en sauron, `bash backup-trilium.sh` (si da "Permission denied", `chmod +x backup-trilium.sh`).

## Configuración con MCP

### 1. Crear el token de ETAPI en Trilium
**Opciones → ETAPI → Crear nuevo token ETAPI**, con el nombre `claude-mcp`. Trilium guarda solo el hash y muestra el token una única vez. No publicarlo en el repositorio ni en capturas.

### 2. Editar la configuración de Claude Desktop
**Ajustes → Aplicación de escritorio → Extensiones → Servidores MCP locales → Editar configuración** abre `claude_desktop_config.json`. Añadir el bloque `mcpServers` (plantilla en `deploy/mcp/claude_desktop_config.ejemplo.json`):

```json
{
  "mcpServers": {
    "trilium": {
      "command": "npx",
      "args": ["triliumnext-mcp"],
      "env": {
        "TRILIUM_API_URL": "https://trilium.trixieando.es/etapi",
        "TRILIUM_API_TOKEN": "<token de ETAPI>",
        "PERMISSIONS": "READ"
      }
    },
    "obsidian": {
      "command": "npx",
      "args": ["-y", "@modelcontextprotocol/server-filesystem", "C:\\PI"]
    }
  }
}
```

- `PERMISSIONS` es `READ` (solo lectura) o `READ;WRITE` (lectura y escritura). Empezar con `READ`.
- En el servidor `obsidian`, la última ruta es la carpeta a la que se da acceso. Conviene limitarla a la bóveda (`C:\PI\DOCUMENTACION-PI-ASIR`) para que la IA no vea otras carpetas.

### 3. Reiniciar y comprobar
Cerrar Claude Desktop del todo y abrirlo de nuevo. En **Servidores MCP locales** deben aparecer `trilium` y `obsidian` en ejecución.

## Uso con MCP
Ejemplos de peticiones en un chat de Claude Desktop:
- "Usa el conector de Trilium para buscar la nota ADR-005 y resumirla".
- "Crea en Trilium, dentro de Actas de reuniones, una nota con el acta de hoy" (hay que dar el contenido; requiere `READ;WRITE`).
- "Usa el conector obsidian para listar los archivos de la bóveda y leer el README".
- "Crea en la bóveda una nota `docs/prueba-mcp.md`". Después se revisa en Obsidian y se sube con *Git: Commit all changes* y *Git: Push*.

## Sin MCP: la API ETAPI desde PowerShell
Es la misma API que usa el conector, llamada directamente. Se necesita un token de ETAPI (por ejemplo, `script-etapi`).

1. Guardar el token en una variable de entorno sin que se vea en pantalla:
   ```powershell
   $s = Read-Host "Token" -AsSecureString
   $env:TRILIUM_TOKEN = [Runtime.InteropServices.Marshal]::PtrToStringAuto([Runtime.InteropServices.Marshal]::SecureStringToBSTR($s))
   ```
2. Comprobar la conexión:
   ```powershell
   Invoke-RestMethod -Uri "https://trilium.trixieando.es/etapi/app-info" -Headers @{Authorization=$env:TRILIUM_TOKEN}
   ```
   Devuelve la versión de Trilium (0.108.0 en la prueba) y datos de la base de datos.
3. Buscar notas:
   ```powershell
   Invoke-RestMethod -Uri "https://trilium.trixieando.es/etapi/notes?search=ADR-006" -Headers @{Authorization=$env:TRILIUM_TOKEN}
   ```
4. Crear una nota (con `POST /etapi/create-note` y un cuerpo JSON con `parentNoteId`, `title`, `type` y `content`): hay plantillas en `SCRIPTS/08_union_con_y_sin_MCP`. Esta operación no se ha probado.

Para Obsidian sin MCP basta con el flujo normal: editar la bóveda, hacer commit y push, y dar el repositorio de GitHub a la IA.

## Pruebas realizadas

| Fecha | Prueba | Resultado |
|---|---|---|
| 17/12/2026 | Trilium con MCP, lectura: resumen del ADR-005 | Correcto |
| 17/12/2026 | Trilium con MCP, escritura: nota "Acta 17-12-2026 (creada vía MCP)" | Correcta, visible en la web de sauron |
| 18/12/2026 | Obsidian con MCP, lectura: listado de la bóveda y lectura del README | Correcto |
| 18/12/2026 | Obsidian con MCP, escritura: nota `docs/prueba-mcp.md` | Creada, visible en Obsidian y en GitHub tras commit y push |
| 18/12/2026 | Claude actualiza esta documentación con el servidor `filesystem` y añade el ADR-006 y errores a la bitácora con el conector de Trilium | Correcto, con una limitación del servidor `filesystem` (ver más abajo) |
| 18/12/2026 | Trilium sin MCP: `app-info` y búsqueda de `ADR-006` con ETAPI desde PowerShell | Correcto |

## Seguridad
- El token de ETAPI da acceso completo según sus permisos. No pasa por el segundo factor (TOTP), así que debe protegerse como una contraseña.
- Usar el mínimo de permisos y hacer copia antes de escribir.
- Dejar `PERMISSIONS` en `READ` cuando no se escriba, y sustituir o revocar el token (Opciones → ETAPI → papelera) si se ha expuesto o ya no se usa.
- Guardar el token sin mostrarlo (por ejemplo, con `Read-Host -AsSecureString`) y no incluirlo en capturas.
- El contenido de las notas que lee la IA pasa a formar parte de la conversación.
- El servidor `filesystem` solo accede a la carpeta indicada, pero dentro de ella ve también `.git` y `.obsidian`.

## Limitaciones
- El conector funciona en Claude Desktop con Node.js instalado, no en la versión web ni en el móvil.
- Depende de que sauron y Nginx Proxy Manager estén en marcha.
- `triliumnext-mcp` es un proyecto de terceros descrito por sus autores como un prototipo.
- El servidor `filesystem` de esta instalación no pudo modificar archivos existentes: devuelve "was replaced while it was being opened". Se evita moviendo primero el archivo original a otra carpeta y escribiendo uno nuevo en su sitio. Crear archivos nuevos funciona sin problema.

## Problemas frecuentes

| Síntoma | Causa | Solución |
|---|---|---|
| `./backup-trilium.sh: Permission denied` | El script no tiene permiso de ejecución | `chmod +x backup-trilium.sh` o `bash backup-trilium.sh` |
| El servidor no aparece en ejecución | Falta Node.js, hay un error en el JSON o no se reinició la aplicación | Comprobar `node -v`, validar el JSON y cerrar Claude Desktop del todo antes de abrirlo |
| Claude no puede crear notas en Trilium | `PERMISSIONS` está en `READ` | Cambiar a `READ;WRITE` y reiniciar Claude Desktop |
| Claude crea la nota de Obsidian en otra carpeta | La ruta indicada no existe dentro de la carpeta permitida | Indicar la ruta completa de la bóveda, por ejemplo `C:\PI\DOCUMENTACION-PI-ASIR\docs` |
