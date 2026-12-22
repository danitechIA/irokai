# Pruebas de Irokai

Tres niveles. Todos se ejecutan solos en GitHub Actions (`.github/workflows/ci.yml`) y también a mano.

| Nivel | Qué prueba | Cuándo | A mano |
|---|---|---|---|
| **Unitarias** (`pruebas/test_irokai.py`, 33) | La lógica de cada pieza por separado, con comandos simulados y una clave de firma desechable | Cada push (~15 s) | `python3 -m unittest discover -s dev/ci/pruebas -v` |
| **Compositores** (`compositores.sh`) | Irokai en marcha en sway, niri, labwc y Wayfire, sin pantalla ni gráfica: arranque, atajos, escritorios, minimizar, avisos, captura, bloqueo | Cada push, uno por trabajo | `dev/ci/compositores.sh niri` |
| **Instalación** (`instalacion.sh`) | Instalar y desinstalar en un HOME vacío en Arch (sin base, como EndeavourOS) y CachyOS, validando con `Hyprland --verify-config` | Los lunes y antes de publicar (~6 min cada distro) | `dev/ci/instalacion.sh` · `IROKAI_SKEL=/nonexistent dev/ci/instalacion.sh` simula Arch |
| **En vivo** (`vm.sh` + `en-marcha.sh`, 53) | Irokai entero con Hyprland y Noctalia reales en una VM Arch (KVM + virtio-gpu) | Cada noche y a mano (~10 min) | `gh workflow run CI` (en la VM de GitHub; en local consume mucha CPU) |

## Qué cubren

**Unitarias:** qué paquetes retener al actualizar el sistema · la prueba de contrato detecta comandos y funciones que faltan · Irokai funciona sin licencia · actualizar Irokai desde un zip (instala la firmada, rechaza la manipulada, no baja de versión, vuelve atrás) · lo que escribe `pantallas` en cada modo, el ciclo y «sin cable» · cuándo un vídeo necesita copia ligera (4K, 60 fps) · paleta de una imagen, copia a tamaño de pantalla, limpieza de caché · atajos sin teclas F · dock · comparación de versiones · la base de Hyprland tiene lo que el instalador modifica.

**En vivo:** arranque · tarjetas del selector listas antes de abrirlo · contrato · diagnóstico · estado del Centro · atajos · poner un fondo (copia de pantalla, estética, colores en kitty y bordes, bienvenida) · Super+N · cambiar de estética · fondo animado (mpvpaper, capa) · **regresiones del modo juego** (congela, fondo fijo cierra el vídeo congelado, animado elegido en juego, al volver arranca, quitar) · copias ligeras (4K y GIF) · rendimiento alto/equilibrado/ligero · modos juego/ahorro/normal · animaciones · sonidos · ventanas (abrir, minimizar, restaurar) · 6 paneles sin errores, **con capturas** · widgets · grabar pantalla · evento de monitor · cerrojo (órdenes a la vez, ráfaga de Super+N) · carga en reposo · desinstalar en marcha.

Las capturas y registros de la prueba en vivo se descargan del resultado de la CI: `gh run download <id> -n irokai-en-vivo`.

## Fallos que ya han encontrado
- `rsync` sin `--checksum` podía dejar archivos sin actualizar (mismo tamaño y fecha en el zip).
- La migración de Noctalia se quedó sin ruta (`local nc`) tras un cambio.
- `apps_ligeras` escribía en `~/.local/share/applications` sin crearla.
- Sin uwsm o con una sola gráfica, el diagnóstico daba un error falso («intel» adivinado).
- mpvpaper a veces no atiende SIGTERM: ahora se fuerza tras 1 s.
- **Vistos en las capturas** (las pruebas automáticas no los veían):
  - el asistente de bienvenida de Noctalia salía al instalar y gastaba un 42 % de CPU sin parar;
  - el monitor del sistema y el panel Hoy decían «NVIDIA dormida» y «GPU Intel» en equipos sin NVIDIA ni Intel;
  - el selector de fondos salía vacío la primera vez (las tarjetas se generaban al abrirlo).
  **Mirar las capturas de cada ejecución nocturna importa tanto como el ✔.**

## Añadir una prueba
- **Lógica nueva** (un script de `share/`, una función de `bin/irokai`): una clase o un método en `pruebas/test_irokai.py`. Usa `Temporal` (carpeta y HOME temporales) y `stub()` para simular comandos.
- **Función visible** (un atajo, un panel, un modo): una línea `prueba "nombre" 'comando que acaba bien si funciona'` en `en-marcha.sh`, en su sección.
- **Cada fallo arreglado, su prueba de regresión**, para que no vuelva.

## Ratón (`dev/ci/raton.sh`)
Componentes reales del Centro (editor de colores, bienvenida, inspector de widgets) manejados con el ratón simulado de
QtTest (`dev/ci/raton/shell.qml`, 25 comprobaciones), con carpetas de ajustes de usar y tirar. Necesita una sesión
Wayland: en el PC, `AISLAR=1 dev/prueba-anidada.sh 120 dev/ci/raton-anidado.sh` (resultado en `$SALIDA/raton.txt`);
en la VM lo lanza `en-marcha.sh`.

## Otras distros, en una máquina virtual completa
`dev/vm-distro.py instalar fedora|debian|suse` y luego `dev/vm-distro.py probar <distro> [sway niri labwc wayfire hyprland]`: imagen oficial, instalador de
verdad, sesión con systemd, teclas por el teclado de la máquina y fotos de su pantalla. En tu PC, sin ventana, 3 núcleos y 3 GB cada una (dos a la vez como mucho).
