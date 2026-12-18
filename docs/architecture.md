# Arquitectura del despliegue

**Dirigido a:** quien necesite entender cómo está montado el entorno antes de tocarlo o replicarlo. Para montarlo paso a paso, ver [deployment.md](deployment.md).

## Visión general
El entorno corre en un único portátil con Windows 11. Tiene dos piezas independientes:

- **Trilium Notes**, que corre en un contenedor Docker y se usa desde el navegador. Es la bitácora del proyecto.
- **Obsidian**, que trabaja sobre un clon local de este repositorio. El plugin Git sube los cambios a GitHub.

## Componentes

| Componente | Función | Ubicación |
|---|---|---|
| Docker Desktop (WSL 2) | Motor que ejecuta el contenedor | Windows 11 |
| Contenedor `trilium` | Servidor de Trilium Notes, puerto 8080 | `C:\stacks\trilium` |
| Volumen `trilium-data` | Base de datos y configuración de Trilium | `C:\stacks\trilium\trilium-data` |
| Obsidian + plugin Git | Edición de la documentación y control de versiones | Windows 11 |
| Repositorio local | Vault de Obsidian | `C:\PI\DOCUMENTACION-PI-ASIR` |
| Repositorio remoto | Copia publicada y respaldo | GitHub, `leinadesp/DOCUMENTACION-PI-ASIR` |

## Diagrama de componentes

```mermaid
flowchart LR
    NAV["Navegador<br/>http://localhost:8080"]
    subgraph PC["Portátil con Windows 11"]
        subgraph DD["Docker Desktop (WSL 2)"]
            TRI["Contenedor trilium<br/>imagen triliumnext/trilium<br/>puerto 8080"]
        end
        DATA[("trilium-data<br/>C:/stacks/trilium")]
        OBS["Obsidian<br/>plugin Git"]
        REPO["Repositorio local<br/>C:/PI/DOCUMENTACION-PI-ASIR"]
    end
    GH[("GitHub<br/>leinadesp/DOCUMENTACION-PI-ASIR")]
    NAV -->|HTTP| TRI
    TRI ---|volumen| DATA
    OBS ---|vault| REPO
    REPO <-->|git push / pull| GH
```

## Despliegue en servidor online (sauron)
Trilium también está desplegado en **sauron**, un VPS Debian 13 con Docker. Nginx Proxy Manager (NPM) atiende el dominio, termina el HTTPS con Let's Encrypt y reenvía el tráfico al contenedor por la red Docker `proxy`. El contenedor no publica puertos en el servidor.

```mermaid
flowchart LR
    USR["Navegador<br/>https://trilium.trixieando.es"]
    DNS["DNS Nominalia<br/>registro A trilium<br/>91.142.222.20"]
    subgraph VPS["sauron (VPS Axarnet, Debian 13)"]
        NPM["Nginx Proxy Manager<br/>HTTPS + Let's Encrypt<br/>puertos 80 y 443"]
        subgraph NET["red Docker proxy"]
            TRI["Contenedor trilium<br/>puerto interno 8080<br/>sin puertos publicados"]
            OTR["Otros stacks<br/>portainer, cripta, ukuma..."]
        end
        VOL[("/stacks/trilium/trilium-data")]
    end
    USR -->|"1. resuelve"| DNS
    USR -->|"2. HTTPS 443"| NPM
    NPM -->|"3. HTTP trilium:8080"| TRI
    TRI --- VOL
    NPM --> OTR
```

## Flujo de sincronización de Obsidian

```mermaid
sequenceDiagram
    actor U as Usuario
    participant O as Obsidian (vault)
    participant G as Git local
    participant GH as GitHub
    U->>O: Escribe o edita una nota en docs/
    U->>O: Git: Commit all changes
    O->>G: git add y git commit
    U->>O: Git: Push
    O->>G: git push
    G->>GH: Sube el commit a main
    GH-->>U: La nota aparece en /docs del repositorio
```

## Persistencia de datos
- Los datos de Trilium están en `C:\stacks\trilium\trilium-data` (portátil) y en `/stacks/trilium/trilium-data` (sauron), montada como volumen dentro del contenedor. Se conservan aunque el contenedor se pare o se recree.
- Las notas de Obsidian son archivos Markdown del repositorio local. La carpeta `.obsidian/` (configuración local) está excluida con `.gitignore` y no se sube.

## Decisiones de arquitectura
Se registran como ADR en la bitácora de Trilium. Resumen:

| ADR | Decisión | Motivo |
|---|---|---|
| ADR-001 | Desplegar Trilium (Docker) y Obsidian (vault sincronizado con Git) | Cumplen la práctica y se ponen en marcha con rapidez. BookStack y Wiki.js necesitan base de datos aparte, y Confluence es SaaS de pago |
| ADR-002 | Cada servicio Docker en `stacks/<servicio>` | Facilita copias de seguridad, migración y revisión |
| ADR-003 | Trilium en sauron, detrás de NPM, sin puertos publicados | El enunciado exige un servidor online; HTTPS con Let's Encrypt y mismo esquema que el resto de servicios |
| ADR-004 | Publicar `docs/` con GitBook mediante Git Sync desde GitHub | El enunciado pide un GitBook a partir del repositorio; la fuente de verdad sigue siendo Git y el sitio se actualiza con cada push |
| ADR-005 | Autenticación en dos pasos (TOTP) en Trilium | Está publicado en Internet y solo lo protegía una contraseña. TOTP viene incluido en Trilium y no requiere servicios externos |
| ADR-006 | Conector MCP entre Claude y Trilium | El MCP integrado de Trilium solo es accesible desde localhost. Se usa el servidor externo `triliumnext-mcp` por ETAPI, con token dedicado y permisos mínimos |

## Consideraciones de seguridad
- En el portátil, Trilium sirve su interfaz por **HTTP sin cifrar** en el puerto 8080. Al ser un entorno local no supone problema.
- En sauron, el acceso es solo por **HTTPS** a través de NPM (certificado de Let's Encrypt) y el contenedor no publica puertos. El inicio de sesión exige la contraseña de Trilium y un código de **autenticación en dos pasos (TOTP)** de una aplicación del móvil (ADR-005). Los códigos de recuperación se guardan fuera del móvil.
- La contraseña de Trilium la establece el usuario en el asistente inicial y no se guarda en este repositorio.
- El conector MCP (ADR-006) usa un token de ETAPI, que no pasa por el 2FA: se guarda solo en la configuración local de Claude Desktop, nunca en el repositorio, y se revoca al terminar.

## Limitaciones
- Entorno de un solo equipo y un solo usuario: no hay alta disponibilidad ni colaboración en tiempo real.
- No hay copias de seguridad automáticas: en sauron se hacen con `deploy/sauron/backup-trilium.sh` y en el portátil de forma manual (ver [user_manual.md](user_manual.md)).
- La bitácora viva está en sauron; la instancia del portátil deja de ser la copia de trabajo.
