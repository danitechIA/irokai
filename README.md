# 色界 Irokai

**Español** · [English](README.en.md)

[![色界 Usuarios de Irokai](https://img.shields.io/badge/dynamic/json?url=https%3A%2F%2Firokai-descargas.irokai-descargas.workers.dev%2Fusuarios&query=%24.activos&label=%E8%89%B2%E7%95%8C%20Usuarios%20de%20Irokai&color=B3261E&style=for-the-badge&cacheSeconds=3600)](https://discord.gg/xhvK4FKjq3)
[![Únete al Discord](https://img.shields.io/badge/Discord-%C3%9Anete%20a%20la%20comunidad-5865F2?logo=discord&logoColor=white&style=for-the-badge)](https://discord.gg/xhvK4FKjq3)
[![Beta](https://img.shields.io/badge/estado-beta-orange?style=for-the-badge)](#)
[![Licencia GPL-3.0](https://img.shields.io/badge/licencia-GPL--3.0-blue?style=for-the-badge)](LICENSE)

> [!WARNING]
> **Irokai 3 está en beta: puede contener errores.** Si encuentras alguno, abre un *issue* o cuéntalo en el [Discord](https://discord.gg/xhvK4FKjq3). La instalación guarda una copia de tu configuración y `uninstall.sh` lo deshace.

**Tu escritorio Linux, con una estética para cada fondo.**
Irokai 3 convierte Hyprland en un escritorio propio, de cristal y hecho a medida (Irokai Shell), que cambia de look entero con un atajo: colores, bordes, animaciones, prompt de la terminal, logo de bienvenida y VS Code, todo a juego con el fondo que elijas.

## Qué incluye

| | |
|---|---|
| 🎨 **22 estéticas** | Samurái, Sakura, Shōnen, Manga, Anime, Lo-fi, Retro, Pixel, Mecha, Calma, Montaña, CachyOS y Animado, y 9 temas clásicos fijos (Catppuccin, Dracula, Everforest, Gruvbox, Kanagawa, Nord, One Dark, Rosé Pine y Tokyo Night). Cada carpeta tiene la suya y, además, **cada fondo aporta sus propios colores**: estética única por fondo. **Editor de estéticas** en el Centro para cambiar nombre, kanji, colores, animaciones, esquinas, bordes y separación. |
| 🌈 **Colores a medida** | Intensidad (suaves a muy vivos), cuál de los colores del fondo manda, **bloquear colores** al cambiar de fondo y acento a mano. |
| 🗾 **Escritorios enteros** | 47 ya hechos, con su barra, sus widgets, sus paneles y sus colores (`Super+Alt+E` o `irokai escritorio poner <id>`). Se prueban sin cerrar el panel y Ctrl+Z vuelve atrás. |
| 🧱 **Widgets** | 30 tipos (reloj, tiempo, música, calendario, tareas, hábitos, notas, luna, carpeta, buscador…). `Super+Shift+E` para moverlos; en pantallas pequeñas se encogen lo justo para no pisarse. |
| 🔎 **Lanzador** | `Super+Espacio`: apps y lo que ofrece cada una, archivos, cuentas, emojis, escritorios y ajustes, que se cambian sin salir. |
| 💾 **Perfiles** | Guarda tu escritorio entero (aspecto, estética, fondo y colores) con un nombre y vuelve a él con un clic. |
| 🖼️ **Fondos** | 44 fondos originales + 4 animados (arte propio de Irokai). Selector en carrusel de tarjetas inclinadas (mantén Super+N) con **favoritos ♥**, **ocultar**, orden y la paleta de cada fondo; **fondo según la hora del día**, tu propia carpeta, siguiente o aleatorio por categoría, cambio automático, descarga de packs de la comunidad y búsqueda de fondos aptos para todos los públicos (`irokai fondos buscar`). |
| 🗂️ **Paneles propios** | Centro (Super+M) con tu fondo y su sello, panel Hoy (Super+O), rueda de acciones rápidas (Super+K), lanzador en cuadrícula (Super+S), selector en carrusel o panal con filtro por color, reloj, tiempo y monitor: todo con los colores de tu fondo. |
| 🎬 **Fondos animados** | Vídeos y GIF como fondo (mpvpaper). Se pausan solos con juegos o vídeos a pantalla completa. |
| 🌀 **Animaciones** | 6 perfiles: fluida (curvas Material 3, la de serie), suave, rápida, rebote, dramática y mínima. Los paneles se deslizan desde su borde. Cada estética trae el suyo. Todos con curvas cúbicas, sin rebotes ni muelles: se ven limpios aunque la gráfica vaya justa. |
| 🔊 **Sonidos** | Inicio de sesión, bloqueo, volumen, cargador… y, si quieres, también al abrir y cerrar ventanas. |
| 🖥️ **Pantallas** | Solo externa, solo portátil, las dos o espejo. Monitor a la izquierda, derecha, arriba o abajo. Frecuencia a tu elección (`irokai hz 60\|120\|144\|max`, en Ajustes o en el monitor del sistema): no depende de ningún modo. |
| ⌨️ **Centro Irokai** | `Super+M`: un panel con todo (fondos, estética, herramientas, ajustes y atajos con buscador). `Super+I` abre los ajustes, `Super+H` los atajos y `Super+Y` las estéticas. |
| 🧰 **Herramientas** | Grabar la pantalla con sonido (`Super+Alt+R`, la codifica la gráfica), copiar el texto de cualquier zona de la pantalla (`Super+Shift+T`, sin internet), captura y anotación, cuentagotas, mezclador de volumen, espacio en disco, particiones, impresoras y puntos de restauración del sistema (copias btrfs automáticas antes de cada actualización). |
| 🧩 **Plugins** | Letras de canciones sincronizadas, actualizaciones del sistema y chuleta visual. |
| ➕ **Cualquier fondo** | `fondo añadir <imagen, carpeta o enlace>`: Irokai lee sus colores, elige estética y lo configura todo solo. |
| 🚀 **Rendimiento** | `irokai rendimiento auto\|alto\|equilibrado\|ligero` (o Super+I): ajusta transiciones, desenfoque y sombras de una vez. «auto» elige según la gráfica que dibuja el escritorio y si vas con batería. Los fondos se muestran con una copia a tamaño de pantalla (los originales no se tocan): cambiar de fondo cuesta hasta 3× menos CPU. |
| 🎮 **Modos** | Se aplican al instante, sin recargar el escritorio. Juego (`Super+G`): quita efectos pesados, y todo lo que abras usa la gráfica dedicada (NVIDIA). Ahorro de batería (`Super+B`): menos efectos y CPU en ahorro. Luz nocturna con `Super+Alt+N`. |
| 🕐 **Irokai Escritorio** | Widgets propios y minimalistas: **reloj** (2.ª zona horaria, progreso del día), **tiempo** (MET Norway, sin cuenta; ciudad automática por tu zona horaria y botón Sincronizar) y **sistema** (CPU, GPU NVIDIA/Intel, RAM, red, disco). Un clic los despliega con más datos; otro clic abre su panel: calendario, temporizador y cronómetro · previsión por horas y 7 días · monitor con procesos y «Finalizar tarea». No despiertan la NVIDIA (ahorran batería). |
| 🧩 **Widgets movibles** | `Super+Shift+E`: arrastra cualquier widget o cambia sus ajustes (engranaje). |
| ⚙️ **Ajustes** | `Super+I`: todo configurable desde un menú (o `~/.config/irokai/irokai.conf`). |
| 🆓 **Libre** | Código abierto con licencia GPL-3.0: sin claves, sin límite de ordenadores y con todas las funciones. |
| 🩺 **Diagnóstico, reparación y soporte** | `irokai reparar` (o el botón del Diagnóstico) lo deja como debe estar sin reinstalar. `irokai diagnostico` revisa Hyprland, el escritorio de Irokai, la gráfica, el fondo animado y los programas, y dice cómo arreglar lo que falle. `irokai soporte` crea un informe sin datos personales para pedir ayuda. |
| ⬆️ **Actualizaciones seguras** | `irokai actualizar` avisa de versiones nuevas y las instala: con git si lo clonaste, o desde zips firmados por el autor. Guarda la versión anterior y vuelve atrás sola si la nueva falla (`irokai actualizar volver`). |
| 🎥 **Modo demo** | `irokai demo --grabar video.mp4` enseña todo automáticamente para grabar vídeos. |
| 💻 **VS Code y Spotify** | Instalados y configurados: VS Code se viste con tu estética y Spotify (cliente oficial) se integra con el reproductor del escritorio. Otras apps a juego, en la guía. |
| 🎨 **Tus apps a juego** | Más de 50 apps toman los colores de tu fondo solas, en cuanto las instalas: Obsidian, OBS, Telegram, GIMP, LibreOffice, Brave, Thunderbird, Yazi, Claude Code… (`irokai apps` dice cuáles tienes). |
| 📖 **Guía** | Guía interactiva en español para aprender a usar todo el sistema. |

## Requisitos

### En qué funciona

| Distribución | Estado |
|---|---|
| **CachyOS** (edición Hyprland) | ✅ Recomendada: donde más probado está |
| **Arch Linux**, **EndeavourOS** y otras basadas en Arch | ✅ Funciona: Arch se prueba entera antes de cada versión |
| **Fedora 44**, **Debian** testing/sid, **openSUSE Tumbleweed** | 🧪 En pruebas (en openSUSE, Quickshell viene de un repositorio de terceros: el instalador te pregunta antes) |
| **Void Linux** | 🧪 En pruebas, comprobado solo con sway |
| **Otras** (Gentoo, NixOS, Alpine…) | ❔ Sin probar: los programas los pones tú y el instalador te dice cuáles faltan antes de tocar nada |
| **Ubuntu**, **Linux Mint** y Debian 13 | ❌ Todavía no: sus repositorios no traen Quickshell |

| Compositor | Estado |
|---|---|
| **Hyprland** 0.55 o superior, con configuración en Lua | ✅ Completo |
| **sway** | 🧪 En pruebas |
| **niri** | 🧪 En pruebas; no permite minimizar ventanas |
| **labwc** | 🧪 En pruebas; Irokai no puede mover ventanas a otro escritorio |
| **Wayfire** | 🧪 En pruebas |
| **KDE Plasma**, **COSMIC** | ❔ Sin probar |
| **GNOME**, **river** y los escritorios X11 | ❌ No funciona |

Combinaciones probadas de principio a fin en máquinas virtuales (inicio de sesión, atajos, paneles, avisos, capturas y bloqueo):

| | Hyprland | sway | labwc | niri | Wayfire |
|---|:---:|:---:|:---:|:---:|:---:|
| **Fedora 44** | no lo trae | ✔ | ✔ | ✔ | ✔ |
| **Debian testing** | ✔ | ✔ | ✔ | no lo trae | no lo trae |
| **openSUSE Tumbleweed** | ✔ | ✔ | ✔ | ✔ ¹ | ✔ |

¹ Desde Irokai 3.2.

«En pruebas» quiere decir que ahí falta probarlo en equipos reales: si lo usas, cuéntanos cómo va. Fuera de Hyprland van la barra, el dock, los paneles, los widgets y los fondos (`irokai compositor`); elegir y colocar pantallas, en sway y niri; los modos y las animaciones de ventanas son solo de Hyprland.

### Qué más hace falta

- **Quickshell** (de los repositorios oficiales): sobre él va Irokai Shell, el escritorio propio de Irokai (barra, dock, lanzador, avisos, Centro, widgets y pantalla de bloqueo). Noctalia puede seguir instalado: Irokai lo deja parado.

## Instalación

```bash
git clone https://github.com/danitechIA/irokai.git ~/.local/share/irokai/programa
~/.local/share/irokai/programa/install.sh
```

Irokai se queda en `~/.local/share/irokai/programa` (no borres esa carpeta) y se actualiza con `irokai actualizar`.

O descarga el `.tar.gz` de la última versión desde las *Releases*, descomprímelo y haz **doble clic en «Instalar Irokai»**: se copia solo a esa misma carpeta.

El instalador:
- instala lo que falta (te pedirá la contraseña);
- guarda una copia de tu configuración en `~/.local/share/irokai/copias/`;
- lo integra todo sin pisar tus atajos ni tus archivos.

Opciones:
- `--sin-paquetes`: no instala paquetes.
- `--con-plasma`: instala también KDE Plasma como segundo escritorio.
- `--si`: responde que sí a todo.

Para desinstalarlo: `~/.local/share/irokai/programa/uninstall.sh`. Devuelve tu escritorio a como estaba y no borra tus fondos.

## Uso rápido

| Atajo | Qué hace |
|---|---|
| `Super + M` | Menú de Irokai |
| `Super + Y` | Elegir estética |
| `Super + N` / `Super + Shift + N` | Siguiente fondo de la carpeta / siguiente carpeta |
| `Super + Ctrl + N` | Elegir fondo con vista previa |
| `Super + Alt + W` / `Super + Ctrl + W` | Siguiente fondo animado / quitarlo |
| `Super + Alt + P` / `Super + Shift + P` | Modo de pantallas / ajustes de pantallas |
| `Super + Alt + T` | Claro / oscuro |
| `Super + Alt + S` / `Super + Alt + A` | Sonidos sí o no / siguiente animación |
| `Super + H` | Todos los atajos |
| `Super + I` | Ajustes |
| `Super + Shift + S` | Captura con editor (como Windows) |
| `Super + Alt + R` | Grabar la pantalla (otra vez para parar) |
| `Super + Shift + L` | Siguiente look del escritorio |
| `Super + Shift + E` | Mover widgets del escritorio |
| `Super + G` / `Super + B` | Modo juego / modo ahorro |
| `Super + Alt + ↓` / `Super + Alt + ↑` | Minimizar ventana / recuperarla (como en Windows) |
| `Super + Alt + G` | Guía |

## Rendimiento y fluidez

Irokai está pensado para ir fluido también en portátiles con gráfica integrada. Lo que hace por ti:

| | |
|---|---|
| **Sin desenfoque en «equilibrado»** | El desenfoque duplicaba el trabajo de la gráfica (medido: 22 % → 12 % de su potencia con una terminal animándose). La transparencia se mantiene, porque sola casi no gasta. «alto» lo vuelve a activar. |
| **Frecuencia elegible** | A 60 Hz cada animación dibuja menos de la mitad de fotogramas que a 144 Hz. Se cambia con `irokai hz`, en Ajustes (Super+I) o en el monitor del sistema (Ctrl+Shift+Esc), y no cambia con los modos. |
| **Gráfica del escritorio automática** | El escritorio nunca se dibuja en una gráfica para mostrarse por la otra (eso copia cada fotograma con la CPU). En portátiles híbridos va en la integrada y la dedicada (NVIDIA, AMD o Intel Arc) duerme para los juegos; si el monitor está conectado a la dedicada (USB-C/DisplayPort, HDMI de la dedicada, MUX o sobremesa), al iniciar sesión pasa a ella y apaga las pantallas de la integrada. El fondo animado y la grabación usan la misma gráfica. `irokai escritorio-gpu auto\|integrada\|dedicada`; si con la dedicada no arranca 2 veces, vuelve sola a la integrada. |
| **Avisos ligeros** | Los avisos de Irokai salen en un panel propio que se dibuja una vez y se cierra a los 1,2 s (≈2-7 % de la gráfica, frente a ≈23 % de una notificación normal, que se redibuja en cada fotograma). Cambiar de fondo no avisa. `AVISOS=no` en `irokai.conf` los quita. |
| **Portátiles híbridos (Intel + NVIDIA)** | El escritorio se dibuja en la gráfica a la que está conectada la pantalla, igual que en Windows, y la NVIDIA queda para juegos y apps pesadas. Hyprland y el escritorio de Irokai no abren la NVIDIA, así que se duerme cuando no la usas. |
| **Monitor del sistema fiable** | La GPU integrada se mide en % de su potencia real, no en «% de tiempo ocupada» (que marca 80-90 % con media gráfica libre, porque el driver la deja a baja frecuencia a propósito). |
| **Fondos a tamaño de pantalla** | Se muestran desde una copia escalada (los originales no se tocan): hasta 3× menos CPU al cambiar de fondo. |
| **Apps sin despertar la NVIDIA** | VS Code, Discord (Vesktop) y Spotify consultan todas las gráficas al arrancar y despertaban la NVIDIA. Irokai las abre viendo solo la integrada (cuando el escritorio va en ella). |
| **GIF animados como vídeo** | Los GIF se decodifican con la CPU; la primera vez que pones uno, Irokai guarda una copia en H.264 que decodifica la gráfica: la mitad de CPU. |

Medido en un portátil con Intel de 11.ª generación y su gráfica integrada UHD (la más pequeña de su generación) a 1080p, con Discord, VS Code y Spotify abiertos: en reposo, 6-7 % de la gráfica, 8 % de CPU y 28 % de RAM; Super+N, pico del 50 % durante menos de medio segundo.

## Comandos útiles

| Comando | Qué hace |
|---|---|
| `irokai ayuda` | Todos los comandos explicados |
| `irokai estado` | Estética, fondo y modo actuales |
| `irokai fondo añadir <imagen, carpeta o enlace>` | Añade fondos tuyos y los configura solos |
| `irokai arranque` | Lo que arranca al iniciar sesión, con su consumo, para apagarlo o añadir apps (Centro → Arranque) |
| `irokai animados buscar <tema>` | Busca y descarga fondos animados en bucle (MotionBGs, Full HD) |
| `irokai fondos buscar <tema>` | Busca y descarga fondos (Wallhaven, solo aptos para todos los públicos) |
| `irokai modo juego` / `ahorro` / `normal` | Cambia el modo de rendimiento |
| `irokai actualizar` | Actualiza el sistema, avisa si hay versión nueva de Irokai y revisa que todo vaya bien |
| `irokai actualizar irokai` / `volver` | Instala la versión nueva de Irokai / vuelve a la anterior |
| `irokai diagnostico` | Comprueba que todo funcione y dice cómo arreglarlo |
| `irokai soporte` | Informe para soporte, sin datos personales |
| `irokai comunidad` | Abre la invitación al Discord de Irokai |
| `irokai escritorio-gpu` | Qué gráfica dibuja el escritorio (`auto`, `integrada`, `dedicada`) |
| `irokai limpiar` | Borra cachés y restos que ya no hacen falta (`limpiar paquetes` te enseña los paquetes sin usar y pregunta) |

Tab autocompleta los comandos en fish.

## Crea tu propia estética

```bash
irokai estilo nuevo vaporwave           # crea ~/.config/irokai/estilos/vaporwave.conf y la carpeta de fondos
micro ~/.config/irokai/estilos/vaporwave.conf
```

Mete fondos en `~/Imágenes/Wallpapers/vaporwave/` y cada fondo de esa carpeta aplicará tu estética. Las estéticas son archivos de texto sencillos (colores, acento, símbolo, animación, redondeo…), así que es fácil añadir más.

## Estructura

```
bin/irokai            comando principal (fondo, estilo, menu y animado son enlaces a él)
bin/pantallas        monitores
bin/irokai-demo       modo demostración / grabación
share/estilos/       una estética por archivo .conf
share/animaciones/   perfiles de animación (Lua)
share/logos/         logos de la terminal por estética
share/fondos/        lista de packs descargables
config/              integración con Hyprland, fish y configuraciones por defecto
docs/guia/           guía interactiva
```

## Si algo falla

- **El escritorio se cierra:** vuelve solo. Si se cae varias veces seguidas te avisa y lo sigue intentando.
- **Mira qué pasa:** `irokai diagnostico` revisa todo y te dice qué hacer (abre una terminal con Super+Enter).
- **Tras una actualización:** `irokai volver` deja la versión de antes.
- **No ves nada o no puedes entrar:** pulsa Ctrl+Alt+F3, entra con tu usuario y escribe `irokai diagnostico`, `irokai volver` o, para quitarlo todo, `~/.local/share/irokai/programa/uninstall.sh`. Tu configuración de antes vuelve tal cual (las copias están en `~/.local/share/irokai/copias`).
- **Pide ayuda** en el [Discord](https://discord.gg/xhvK4FKjq3) o abre un [*issue*](https://github.com/danitechIA/irokai/issues) con la salida de `irokai diagnostico`.

Irokai se ofrece **tal cual, sin ninguna garantía** (GPL-3.0, secciones 15 y 16). Lo instalas en tu equipo y bajo tu responsabilidad: haz copias de lo que te importe.

## Comunidad

**[Únete al Discord de Irokai](https://discord.gg/xhvK4FKjq3)**: ayuda, escritorios de la gente, ideas y novedades. Desde el escritorio: `irokai comunidad` o Centro (Super+M) → Comunidad.

## Apoyar Irokai

Irokai es gratis y lo seguirá siendo. Si quieres apoyarlo: comparte tu escritorio en el Discord, reporta fallos, aporta código o, cuando abra, llévate un pack de la Tienda (fondos y escritorios hechos a mano).

## Contribuir

Lee [CONTRIBUTING.md](CONTRIBUTING.md). En corto: misma licencia (GPL-3.0), commits firmados con `git commit -s` y las pruebas de `dev/ci` en verde. ¿Un fallo de seguridad? No abras un *issue*: mira [SECURITY.md](SECURITY.md).

## Licencia, marca y créditos

- Código: **GPL-3.0 o posterior** ([LICENSE](LICENSE)).
- Nombre y sello: [MARCA.md](MARCA.md).
- Letras, datos de terceros y dependencias: [LEGAL.md](LEGAL.md) y `share/AVISOS-TERCEROS.txt`.
