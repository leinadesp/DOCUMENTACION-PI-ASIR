# Guía de despliegue

**Dirigido a:** administrador que quiera replicar el entorno desde cero en un Windows 11. Los comandos se ejecutan en **PowerShell como administrador**. Para entender cómo encajan las piezas, ver [architecture.md](architecture.md).

## Requisitos
- Windows 11 con virtualización activada en la BIOS.
- Conexión a internet (se descargan Docker Desktop, la imagen de Trilium y Obsidian).
- Cuenta de GitHub con un repositorio creado para la documentación.

## 1. Instalar WSL 2
Docker Desktop usa WSL 2 como motor. Comprobar si está instalado:

```powershell
wsl --version
```

Si indica que no está instalado, instalar con la distribución por defecto (Ubuntu), crear el usuario de Linux y reiniciar si lo pide:

```powershell
wsl --install
```

Verificar que la distribución usa la versión 2:

```powershell
wsl -l -v
```

## 2. Instalar Docker Desktop
1. Descargar Docker Desktop desde la web oficial de Docker.
2. Ejecutar el instalador y dejar marcada la opción de usar **WSL 2**.
3. Abrir Docker Desktop, aceptar los términos y esperar a **Engine running**.
4. Comprobar las versiones:

```powershell
docker --version
docker compose version
```

## 3. Desplegar Trilium con Docker Compose
Cada servicio Docker vive en su propio directorio dentro de `stacks`:

```powershell
mkdir C:\stacks\trilium
cd C:\stacks\trilium
notepad docker-compose.yml
```

Pegar este contenido en el Bloc de notas y guardar:

```yaml
services:
  trilium:
    image: triliumnext/trilium:latest
    container_name: trilium
    restart: unless-stopped
    ports:
      - "8080:8080"
    environment:
      TRILIUM_DATA_DIR: /home/node/trilium-data
    volumes:
      - ./trilium-data:/home/node/trilium-data
```

> El archivo se crea con el Bloc de notas porque pegar bloques de varias líneas directamente en la consola de PowerShell los desordena.

Arrancar el servicio y comprobarlo:

```powershell
docker compose up -d
docker ps
```

El contenedor `trilium` debe aparecer con estado `Up` y, pasado un rato, `healthy`.

Abrir http://localhost:8080 y completar el asistente: idioma, **Nueva base de conocimientos**, **Vacía** y una contraseña de acceso.

## 4. Clonar el repositorio
Git ya viene instalado en muchos equipos. Comprobarlo:

```powershell
git --version
```

El repositorio se clona en `C:\PI`, no en `stacks` (esa carpeta es solo para servicios Docker):

```powershell
mkdir C:\PI
cd C:\PI
git clone https://github.com/leinadesp/DOCUMENTACION-PI-ASIR.git
```

Excluir la configuración local de Obsidian:

```powershell
Set-Content C:\PI\DOCUMENTACION-PI-ASIR\.gitignore ".obsidian/"
```

## 5. Instalar Obsidian y el plugin Git
Instalar Obsidian (aceptar los términos del origen con `Y`):

```powershell
winget install --id Obsidian.Obsidian -e
```

En Obsidian:
1. En la pantalla de inicio, **Abrir una carpeta como bóveda** y elegir `C:\PI\DOCUMENTACION-PI-ASIR`.
2. **Configuración → Complementos de la comunidad → Salir del modo restringido**.
3. **Buscar**, escribir `git`, abrir el complemento **Git** de Vinzent, **Instalar** y después **Activar**.

## 6. Verificar el despliegue

| Comprobación | Resultado esperado |
|---|---|
| `docker ps` | Contenedor `trilium` en estado `Up` |
| http://localhost:8080 | Interfaz de Trilium |
| Crear una nota en `docs/`, **Ctrl + P** → *Git: Commit all changes* → *Git: Push* | La nota aparece en GitHub dentro de `/docs` |

## 7. Desplegar Trilium en un servidor online (sauron)
Requisitos: un servidor con Docker y Compose, Nginx Proxy Manager (NPM) con una red Docker externa llamada `proxy`, y un dominio con acceso a su DNS. Los archivos están en `deploy/sauron/`.

### 7.1 Registro DNS
Crear un registro A para el subdominio (en el DNS del dominio, por ejemplo Nominalia):

| Campo | Valor |
|---|---|
| Tipo | A |
| Nombre | `trilium` |
| Valor | IP pública del servidor |
| TTL | 1 hora |

Comprobar que resuelve: `nslookup trilium.trixieando.es`.

### 7.2 Llevar los datos existentes (opcional)
Si ya hay una bitácora en el portátil, empaquetar `trilium-data` con el contenedor parado y enviarla al servidor:

```powershell
cd C:\stacks\trilium
docker compose stop
tar -czf $env:USERPROFILE\trilium-data.tar.gz -C C:\stacks\trilium trilium-data
scp $env:USERPROFILE\trilium-data.tar.gz root@IP_DEL_SERVIDOR:~
```

En el servidor, antes de desplegar:

```bash
mkdir -p /stacks/trilium
tar -xzf ~/trilium-data.tar.gz -C /stacks/trilium
ls /stacks/trilium/trilium-data/
```

Si se empieza sin datos, se omite este paso.

### 7.3 Desplegar el stack
Copiar `compose.yaml` y los scripts a una carpeta del servidor y ejecutar:

```bash
bash deploy-trilium.sh
docker compose -f /stacks/trilium/compose.yaml ps
```

El contenedor debe aparecer como `healthy`, sin puertos publicados. El `compose.yaml` no tiene `ports:`: solo se entra por NPM.

### 7.4 Proxy Host en NPM
En NPM, *Hosts → Proxy Hosts → Add Proxy Host*:

| Campo | Valor |
|---|---|
| Domain Names | `trilium.trixieando.es` |
| Scheme | `http` |
| Forward Hostname / IP | `trilium` |
| Forward Port | `8080` |
| Cache Assets | Desactivado |
| Block Common Exploits | Activado |
| Websockets Support | Activado |

En la pestaña *SSL*: *Request a new Certificate* (Let's Encrypt), *Force SSL* y *HTTP/2 Support* activados, *HSTS* desactivado.

### 7.5 Verificar
- `https://trilium.trixieando.es` muestra el inicio de sesión de Trilium con candado.
- `docker restart trilium` y volver a abrir la página: los datos siguen ahí.
- `bash backup-trilium.sh` crea un `.tar.gz` en `/stacks/trilium/backups`.

Si se empieza con una instancia vacía, crear el usuario de Trilium justo al activar el proxy: el asistente de alta lo ve quien llegue primero.

### 7.6 Activar la autenticación en dos pasos (TOTP)
Requiere Trilium 0.107.0 o superior y una aplicación de autenticación en el móvil (Google Authenticator, Microsoft Authenticator, Aegis u otra compatible con TOTP).

1. Abrir **Opciones → Contraseña y autenticación**. Comprobar que *Iniciar sesión con* está en *Contraseña local*.
2. En **Autenticación en dos factores**, pulsar **Configurar**.
3. Escanear el código QR con la aplicación (o escribir el código manual) y escribir el código de 6 dígitos que muestra. Hasta confirmarlo, el TOTP no queda activo.
4. Guardar los **8 códigos de recuperación** fuera del móvil (gestor de contraseñas). Cada uno vale una vez y no vuelven a mostrarse. Marcar la casilla y pulsar **Finalizar configuración**.
5. Refrescar la página: el inicio de sesión pide ahora la contraseña y la **contraseña de un solo uso**.

No publicar el QR, el código manual ni los códigos de recuperación (tampoco en capturas).

## 8. Publicar la documentación con GitBook

La carpeta `docs/` se publica como sitio web con **GitBook** mediante *Git Sync*: cada `git push` a `main` actualiza el sitio.

### 8.1 Archivos necesarios en el repositorio
- `gitbook-docs.yaml` (raíz): describe la estructura del sitio. Define un único espacio, marcado con `default: true`, cuyo contenido está en `./docs`.
- `docs/SUMMARY.md`: índice de páginas (menú lateral del sitio).
- `.gitbook.yaml` (raíz): configuración por espacio (`root: ./docs/`), que se conserva por compatibilidad.

### 8.2 Conectar GitBook con GitHub
1. Crear una cuenta en `gitbook.com` e indicar que los documentos están en un repositorio Markdown de Git.
2. En el sitio, abrir **Git Sync** → **Set up** y elegir **GitHub**.
3. Instalar la aplicación de GitBook en GitHub con **Only select repositories** y elegir `DOCUMENTACION-PI-ASIR`.
4. En la configuración, elegir el repositorio y la rama `main`, con dirección **GitHub → GitBook**. Dejar *Project directory* en `./`.
5. Comprobar que aparece "gitbook-docs.yaml exists on this branch" y pulsar **Sync** → **Import and replace**. El contenido que se sobrescribe es el de GitBook, que está vacío.
6. Esperar a "Git Sync complete" y comprobar la vista previa: cuatro páginas, tablas, bloques de código y diagramas Mermaid.
7. Pulsar **Publish** para obtener la URL pública.

### 8.3 Actualizar el sitio
Editar en Obsidian, **Git: Commit all changes** y **Git: Push**. GitBook sincroniza solo. Si se edita desde GitBook, hacer **Git: Pull** en Obsidian antes de seguir.

## Resolución de problemas

| Síntoma | Causa | Solución |
|---|---|---|
| `wsl --version` dice que WSL no está instalado, y `docker` no se reconoce | Falta WSL y Docker Desktop | `wsl --install`, reiniciar e instalar Docker Desktop |
| Las líneas del `docker-compose.yml` salen desordenadas al pegar en la consola | PowerShell no gestiona bien el pegado multilínea | Crear el archivo con `notepad docker-compose.yml` |
| `localhost:8080` no responde tras reiniciar el equipo | Docker Desktop no está iniciado | Iniciar Docker Desktop y esperar a *Engine running*; si el contenedor no aparece en `docker ps`, ejecutar `docker compose up -d` en `C:\stacks\trilium` |
| `docker compose stop` dice "failed to connect to the docker API" en el portátil | Docker Desktop está cerrado | Iniciar Docker Desktop. Si el motor está parado, el contenedor no está en ejecución y los datos son consistentes |
| NPM muestra "Certbot failed: Some challenges have failed" | Let's Encrypt no pudo validar el dominio porque el registro DNS aún no estaba guardado o propagado | Comprobar `nslookup`, esperar unos minutos y pedir el certificado desde *Edit* del host, pestaña *SSL* |
| NPM dice "trilium.trixieando.es is already in use" | El host ya se creó en un intento anterior (queda como *HTTP Only*) | No volver a pulsar *Add*: editar el host existente y solicitar el certificado en su pestaña *SSL* |
| Al instalar la aplicación de GitBook en GitHub aparece una página de error y, al recargar, "Failed to exchange GitHub OAuth code" | El código de autorización es de un solo uso y falló la primera vez | No recargar esa página: volver a GitBook, **Git Sync** → **Set up** y repetir la instalación desde el principio |
| Git Sync: "gitbook-docs.yaml does not exist on this branch" y **Sync** desactivado | El sitio necesita el archivo de estructura en la raíz del repositorio | Subir `gitbook-docs.yaml` a la raíz, en `main`, y pulsar recargar junto a *Project directory*. No usar *Swap direction* |
| Sync failed: "root site spaces must include exactly one site space with default: true" | Faltaba marcar el espacio principal | Añadir `default: true` al espacio en `gitbook-docs.yaml` y volver a sincronizar |
| No tengo el móvil con la aplicación de autenticación | Falta el segundo factor al iniciar sesión | Escribir la contraseña y un código de recuperación en el campo de la contraseña de un solo uso. Cada código vale una vez; después, regenerar los códigos en **Opciones → Contraseña y autenticación** |
