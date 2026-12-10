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

## Resolución de problemas

| Síntoma | Causa | Solución |
|---|---|---|
| `wsl --version` dice que WSL no está instalado, y `docker` no se reconoce | Falta WSL y Docker Desktop | `wsl --install`, reiniciar e instalar Docker Desktop |
| Las líneas del `docker-compose.yml` salen desordenadas al pegar en la consola | PowerShell no gestiona bien el pegado multilínea | Crear el archivo con `notepad docker-compose.yml` |
| `localhost:8080` no responde tras reiniciar el equipo | Docker Desktop no está iniciado | Iniciar Docker Desktop y esperar a *Engine running*; si el contenedor no aparece en `docker ps`, ejecutar `docker compose up -d` en `C:\stacks\trilium` |
| `docker compose stop` dice "failed to connect to the docker API" en el portátil | Docker Desktop está cerrado | Iniciar Docker Desktop. Si el motor está parado, el contenedor no está en ejecución y los datos son consistentes |
| NPM muestra "Certbot failed: Some challenges have failed" | Let's Encrypt no pudo validar el dominio porque el registro DNS aún no estaba guardado o propagado | Comprobar `nslookup`, esperar unos minutos y pedir el certificado desde *Edit* del host, pestaña *SSL* |
| NPM dice "trilium.trixieando.es is already in use" | El host ya se creó en un intento anterior (queda como *HTTP Only*) | No volver a pulsar *Add*: editar el host existente y solicitar el certificado en su pestaña *SSL* |
