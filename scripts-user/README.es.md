# Scripts de instalación para usuarios

[English](README.md) | [Español](README.es.md)

Esta carpeta contiene el flujo para una persona normal. Al ejecutarlo sin argumentos se abre el asistente interactivo:

```bash
./scripts-user/setup.sh
```

El menú interactivo permite:
- **Compilar e instalar localmente** (con confirmación opcional para reiniciar Plasma Shell);
- **Crear solo el paquete `.plasmoid`** (sin instalar);
- **Actualizar desde el paquete universal más reciente** de `dist/`;
- **Actualizar desde el repositorio Git (git pull)**;
- **Instalar un paquete existente específico** desde una ruta personalizada;
- **Desinstalar** el plasmoide limpiamente del escritorio;
- **Reiniciar Plasma Shell** bajo demanda;
- **Configurar concurrencia de compilación y memoria** (Modo Seguro de 1 núcleo para máquinas virtuales o <= 4 GB de RAM, Balanceado, Rápido o Personalizado);
- **Verificar dependencias de compilación del sistema**.

Configura CMake con `BUILD_TESTING=OFF` y no ejecuta `qmllint` ni CTest. Esas comprobaciones pertenecen al flujo separado para desarrolladores bajo `scripts-dev/`.

## Opciones CLI

También se puede ejecutar sin interacción mediante flags:

```bash
# Compilar e instalar localmente sin reiniciar Plasma Shell
./scripts-user/setup.sh --install --no-restart

# Compilar e instalar limitando a 1 núcleo (Modo Seguro para MV o poca RAM)
./scripts-user/setup.sh --install -j 1

# Crear solo el paquete .plasmoid local usando 4 hilos en paralelo
./scripts-user/setup.sh --build-only --jobs 4

# Actualizar desde el paquete universal más reciente de dist/ y reiniciar Plasma Shell
./scripts-user/setup.sh --update

# Actualizar sin reiniciar Plasma Shell
./scripts-user/setup.sh --update --no-restart

# Descarga el código más reciente del remoto Git configurado
./scripts-user/setup.sh --git-update

# Comprueba si hay actualizaciones sin modificar el checkout
./scripts-user/setup.sh --check-updates

# Comprueba, avanza el checkout si está por detrás y luego recompila e instala
./scripts-user/setup.sh --check-updates --pull

# Desinstalar el plasmoide del escritorio actual
./scripts-user/setup.sh --uninstall
```

`--check-updates` consulta el remoto Git configurado e informa de las versiones
local, remota e instalada, los commits por delante o por detrás y los archivos
rastreados modificados. No modifica el checkout. `--pull` ejecuta
`git pull --ff-only` solo si el checkout está por detrás y no hay archivos
rastreados modificados; después ofrece recompilar e instalar. Ambos requieren un
checkout de Git con una rama upstream configurada.

Solo se puede elegir una acción principal por ejecución. Los modificadores
como `-j/--jobs/--parallel N`, `--no-restart` y `--yes` pueden combinarse con una acción aplicable. El
asistente detecta automáticamente `es`, `de` y `pt_BR` desde el locale del
sistema, con inglés como respaldo. Se puede forzar un idioma con
`--lang es`, `--lang de`, `--lang pt_BR` o `--lang en`. Las traducciones se
mantienen en los catálogos PO y no se duplican dentro del código Bash.

El paquete generado utiliza el sufijo `-local-build.plasmoid`. Está compilado para el sistema actual y no debe publicarse como artefacto universal oficial.

Para instalar un paquete existente directamente:

```bash
./scripts-user/setup.sh ruta/al/paquete.plasmoid
# o seleccionar el paquete universal más reciente de dist/
./scripts-user/setup.sh --update
# o instalar un paquete específico con el instalador universal
./scripts-user/setup-universal.sh [--no-restart] ruta/al/paquete.plasmoid
```

La actualización usa la operación de actualización de KPackage para el mismo
ID del plasmoide: reemplaza el paquete instalado y conserva la configuración
de Plasma, que se guarda fuera del directorio del paquete.

Instalar un paquete existente, desinstalar o reiniciar no requiere la toolchain
de compilación C++. Cada acción comprueba únicamente los comandos que utiliza.

## Archivos internos

- `setup.sh`: comando público de compilación, instalación y reinicio.
- `setup-universal.sh`: instalador de un paquete existente.
- `lib/setup-localization.sh`: detección de locale e integración con gettext.
- `lib/setup-updates.sh`: comprobación de actualizaciones Git y avance opcional.
- `lib/plasma-shell-control.sh`: reinicio compartido y verificado de Plasma Shell.
- `lib/`: implementaciones compartidas de empaquetado e instalación; el usuario
  no debe ejecutarlas directamente.

Para mantener el proyecto, usa los
[scripts de desarrollo](../scripts-dev/README.es.md).
