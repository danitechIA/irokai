# Licencias, créditos y notas legales

## 1. El código de Irokai: GPL-3.0

Copyright © 2026 los autores de Irokai (contacto: irokai.support@proton.me).

Irokai es **software libre**. Puedes usarlo, estudiarlo, cambiarlo y compartirlo según la **GNU General Public License v3.0 o posterior** (archivo [`LICENSE`](LICENSE)). Si distribuyes una versión modificada, tiene que seguir siendo GPL y llevar su código.

Irokai se ofrece **tal cual, sin ninguna garantía**. Antes de instalarse hace una copia de tu configuración y el desinstalador (`uninstall.sh`) la devuelve, pero haz también tus propias copias.

**Contribuciones:** entran con la misma licencia GPL-3.0. Firma cada commit con `git commit -s` (*Developer Certificate of Origin*): con eso declaras que el código es tuyo o que tienes derecho a aportarlo. No hay CLA.

## 2. Lo que va dentro del repositorio y no es código de Irokai

| Qué | Licencia | Dónde está el aviso |
|---|---|---|
| Irokai Display / Irokai Display Bold (letras propias) | OFL-1.1 | `share/fuentes/IrokaiDisplay-OFL.txt` |
| Michroma, Orbitron, Audiowide, Zen Dots, Rubik | OFL-1.1 | `share/fuentes/*-OFL.txt` |
| Syncopate | Apache-2.0 | `share/fuentes/Syncopate-LICENSE.txt` |
| Material Symbols Rounded (iconos de Google) | Apache-2.0 | `share/fuentes/MaterialSymbolsRounded-LICENSE.txt` |
| Plantilla de colores de Hyprland (`share/plantillas/hyprland.lua`, de Noctalia) | MIT | `share/AVISOS-TERCEROS.txt` |
| Nombres de los emoji (`shell/datos/emoji.json`: Unicode CLDR, emoji-test, iso-codes) | Unicode License v3 / LGPL-2.1+ | `share/AVISOS-TERCEROS.txt` |
| Lista de ciudades (`share/ciudades.tsv.gz`, GeoNames) | CC BY 4.0 | `share/AVISOS-TERCEROS.txt` |

Las letras van con su licencia, no se venden sueltas y no se modifican con el mismo nombre.

**Fondos originales** (`share/originales/`): los genera el propio código de Irokai (`generar.py`), son arte propio y van con la misma licencia, **GPL-3.0**.

## 3. Programas de los que depende (no se incluyen)

Irokai **no copia su código**: los instala tu gestor de paquetes desde los repositorios oficiales, igual que si lo hicieras a mano.

| Programa | Licencia | Cómo se usa |
|---|---|---|
| Hyprland | BSD-3-Clause | compositor (pacman) |
| Quickshell | LGPL-3.0 | sobre él va Irokai Shell (pacman) |
| Noctalia | MIT | queda instalado y parado (lo pide la base de CachyOS) |
| kitty | GPL-3.0 | terminal |
| mpv / mpvpaper | GPL-2.0+ / GPL-3.0 | fondos animados |
| fastfetch | MIT | información del sistema |
| starship | ISC | prompt de la terminal |
| Papirus | GPL-3.0 | iconos |
| Fantasque Sans Nerd Font | OFL-1.1 | letra de la terminal |
| Ocean sound theme | LGPL-2.0+ | sonidos (solo los reproduce) |
| GameMode | BSD-3-Clause | modo juego |
| Esfera de música (`tausif/ncs-visualizer` + `aurora-ncs`) | GPL-3.0-or-later | se compila en tu equipo desde su repositorio (`share/esfera_instalar.sh`) |
| Spicetify | LGPL-2.1 | **opcional**, con aviso y «ACEPTO» |
| Vesktop / Vencord | GPL-3.0 | **opcional**, con aviso y «ACEPTO» |
| Visual Studio Code | licencia de Microsoft (no libre) | el instalador lo instala desde AUR (el paquete lo descarga de Microsoft); se usa bajo sus condiciones |

## 4. Servicios de internet que usa

| Servicio | Para qué | Cuándo |
|---|---|---|
| MET Norway (api.met.no, datos CC BY 4.0) | el tiempo | con el tiempo a la vista; sin cuenta. La ciudad se busca sin internet (lista de GeoNames) |
| LRCLIB | letras de canciones | solo al abrir el panel de letras |
| Wallhaven, MotionBGs, colecciones de GitHub | buscar y bajar fondos | solo cuando tú lo pides; **los fondos son de sus autores**, para tu uso personal |
| Web y servidor de Irokai | avisos de versión nueva, Tienda y soporte | al comprobar actualizaciones, al usar la Tienda o al pedir ayuda |
| GitHub | descargar las versiones nuevas | al actualizar, si instalaste Irokai con `git clone` |
| El buscador que elijas (DuckDuckGo, Google…) | buscar en internet desde el lanzador | solo cuando escribes una búsqueda web |

Irokai no lleva analíticas ni rastreo. El informe de soporte no incluye datos personales y solo se envía si tú lo confirmas.

## 5. Fondos de pantalla

- El repositorio **solo incluye fondos originales** generados por su propio código.
- Lo que descargues con `irokai fondos` o `irokai animados` es de sus autores: úsalo en tu escritorio, no lo vendas ni lo redistribuyas.
- Muchas imágenes de internet (anime, fan art, capturas de series…) tienen copyright de sus autores o estudios. No las metas en packs que vayas a compartir.

## 6. Nombres, marcas y créditos

- **«Irokai» y el sello 色界** son la marca del proyecto: lee [`MARCA.md`](MARCA.md). La GPL te deja usar el código, no la marca.
- Los looks y estéticas tienen **nombres propios** (Riel, Pastillas, Samurái, Sakura, Mecha…). No usan personajes, logos ni nombres de franquicias ni de otros proyectos.
- **Temas clásicos:** Catppuccin, Dracula, Nord, Tokyo Night, Gruvbox y Kanagawa son paletas de proyectos libres (MIT y similares). Se usan sus nombres para que se reconozcan, se copian solo los valores de color y no se usan sus logos.
- CachyOS, Arch Linux, Hyprland, Quickshell, Noctalia, Spotify, Discord, Microsoft y Visual Studio Code se nombran **solo para indicar compatibilidad**. Irokai no está afiliado a ninguno de ellos.
- Los diseños de algunos looks se inspiran en ideas comunes de la comunidad de Hyprland (barras, islas, muescas…). Todo el dibujo y el código son propios: no se ha copiado código de otros escritorios.

## 7. Spotify y Discord

Spicetify modifica el cliente de Spotify, y Vesktop es un cliente de Discord de la comunidad. Las condiciones de uso de esos servicios pueden no permitirlo. Por eso en Irokai son **opcionales**, se activan tras un aviso escribiendo ACEPTO y no se anuncian como función.
