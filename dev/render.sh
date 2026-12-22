#!/bin/bash
# Dibuja piezas del escritorio FUERA DE PANTALLA (Quickshell con QT_QPA_PLATFORM=offscreen + OpenGL) y guarda una imagen.
# No se ve nada en la pantalla del escritorio real ni toca sus ajustes (copia del shell en /tmp y casa falsa).
#   dev/render.sh <salida.png> <archivo con el cuerpo QML> [ancho alto] [shell.json falso]
# El cuerpo va dentro de un Rectangle de ese tamaño; puede usar «W.Xxx» (widgets) y cualquier panel por su nombre de archivo,
# Un panel: «CentroPanel { id: p; screen: Quickshell.screens[0] }» y OBJETIVO=p.caja (se captura su caja); RENDER_ESPERA en ms.
# La barra (o el dock): sale como ventana aparte sin anclajes, así que hay que darle ancho y capturar su hijo QML con más piezas
# (la ventana en sí da «grabToImage: item has no QML engine»):
#   Barra { id: p; modelData: Quickshell.screens[0]; implicitWidth: 1920
#       function obj() { const c = contentItem.children; let m = null; for (let i = 0; i < c.length; i++) if (c[i].children.length > (m ? m.children.length : 0)) m = c[i]; return m } }
#   OBJETIVO="p.obj()"   (sale transparente: ponle un fondo al mirarla)
# OJO: lo recortado con ClippingRectangle o MultiEffect (máscaras) sale VACÍO aquí (necesitan la GPU de verdad); no es un fallo del widget.
set -u
SAL="$1"; CUERPO="$2"; ANCHO="${3:-1400}"; ALTO="${4:-900}"; SJ="${5:-}"
rm -f -- "$SAL"   # (a failed run used to say ✔ over the previous picture)
R="$(mktemp -d)"; trap 'rm -rf "$R"' EXIT
cp -r "$(dirname "$0")/../shell" "$R/" && S="$R/shell"
mkdir -p "$R/share" && cp -r "$(dirname "$0")/../share/idiomas" "$R/share/"   # (sin el diccionario, en inglés salían textos en español)
mkdir -p "$R/casa/.config/irokai" "$R/casa/.cache/irokai"
[ -n "$SJ" ] && cp "$SJ" "$R/casa/.config/irokai/shell.json"
# RENDER_CASA=<carpeta>: su contenido se copia en el HOME falso (p. ej. Imágenes/Wallpapers con fondos de prueba)
[ -n "${RENDER_CASA:-}" ] && cp -r "$RENDER_CASA/." "$R/casa/"
# la paleta de colores de ahora (no tiene nada personal) para que se vea como en la pantalla
[ -f "$HOME/.cache/irokai/paleta-rapida.json" ] && cp "$HOME/.cache/irokai/paleta-rapida.json" "$R/casa/.cache/irokai/"
python3 - "$S" <<'PY'
import re, sys, pathlib
S = pathlib.Path(sys.argv[1])
# Fuera de pantalla no hay capas de Wayland: la ventana de la cafeína fuera y los paneles como ventanas normales
p = S / "servicios/Pantalla.qml"; s = p.read_text()
i = s.find("    PanelWindow {\n        id: ventanaCafeina")
if i >= 0:
    j = s.index("    }\n", s.index("IdleInhibitor", i)) + 6; s = s[:i] + s[j:]
p.write_text(s)
p = S / "componentes/Panel.qml"; s = p.read_text()
s = s.replace("PanelWindow {", "FloatingWindow {", 1)
s = re.sub(r"\n    (anchors \{ top: true; bottom: true; left: true; right: true \}|exclusionMode: .*|WlrLayershell\.[a-zA-Z]+: .*)", "", s)
s = s.replace("readonly property bool abierto: pedido && enEstaPantalla", "readonly property bool abierto: true")
s = s.replace("        id: caja\n", "        id: caja\n        Rectangle { anchors.fill: parent; z: -10; color: Paleta.fondo }   // (el fondo de la paleta detrás: en la captura no hay nada)\n", 1)
p.write_text(s)
# la barra, el dock y los avisos (capas de Wayland) también como ventanas normales
for f in (*sorted(str(x.relative_to(S)) for x in (S / "modulos/barra").glob("Barra*.qml")), "modulos/dock/Dock.qml", "modulos/notificaciones/Emergentes.qml", "modulos/osd/Osd.qml", "modulos/anotar/Anotar.qml"):
    p = S / f; s = p.read_text()
    s = s.replace("PanelWindow {", "FloatingWindow {", 1)
    s = re.sub(r"\n    (anchors \{[^}]*\}|exclusiveZone: .*|exclusionMode: .*|WlrLayershell\.[a-zA-Z]+: .*|mask: Region \{[^}]*\}|margins \{[^}]*\})", "", s)
    if f.endswith("Anotar.qml"): s = re.sub(r"readonly property bool abierto: .*", "readonly property bool abierto: true", s, count=1)
    p.write_text(s)
PY
cat > "$S/render.qml" <<QML
import QtQuick
import Quickshell
import Quickshell.Widgets
import "modulos/widgets" as W
import "modulos/centro"
import "modulos/rapidos"
import "modulos/hoy"
import "modulos/lanzador"
import Qt.labs.folderlistmodel
import "modulos/cambiador"
import "modulos/barra"
import "modulos/anotar"
import "modulos/sistema"
import "modulos/sesion"
import "modulos/atajos"
import "modulos/notificaciones" as N
import "modulos/rueda"
import "modulos/letras"
import "modulos/musica"
import "modulos/imagenes"
import "modulos/dock" as DockM   // (el componente Dock se llama igual que el servicio)
import "modulos/bloqueo" as Bloq
import "modulos/vista"
import "modulos/fondos"
import "modulos/osd"
import "modulos/fondo" as FondoM   // (Escritorio: el fondo de pantalla, para la prueba del fundido)
import "nucleo"
import "servicios"
ShellRoot {
    FloatingWindow {
        implicitWidth: $ANCHO; implicitHeight: $ALTO; visible: true; color: "#14171d"
        Rectangle { id: lienzo; anchors.fill: parent; color: "#14171d"
$(cat "$CUERPO")
        }
        Timer { interval: ${RENDER_ESPERA:-4500}; running: true; onTriggered: ${OBJETIVO:-lienzo}.grabToImage(r => { r.saveToFile("$SAL"); Qt.quit() }) }
    }
}
QML
printf '{"screens":[{"name":"HDMI-A-1","x":0,"y":0,"width":%s,"height":%s,"logicalDpi":96,"physicalWidth":527,"physicalHeight":296}]}\n' "${PANTALLA_ANCHO:-1920}" "${PANTALLA_ALTO:-1080}" > "$R/pantalla.json"   # PANTALLA_ANCHO/ALTO: probar pantallas pequeñas
# (sin los XDG_* de la sesión: si no, la copia y lo que lanza leerían o escribirían el estado real del usuario)
env -u XDG_CONFIG_HOME -u XDG_STATE_HOME -u XDG_CACHE_HOME -u XDG_DATA_HOME HOME="$R/casa" QT_QPA_PLATFORM="offscreen:configfile=$R/pantalla.json" QSG_RHI_BACKEND=opengl IROKAI_DEV=1 timeout 40 qs -p "$S/render.qml" 2>&1 \
  | sed "s/\x1b\[[0-9;]*m//g" | grep -E "${RENDER_VER:-ERROR|caused by|TypeError|ReferenceError|is not defined|Cannot read}" | head -${RENDER_LINEAS:-15}   # RENDER_VER=. lo enseña todo
[ -s "$SAL" ] && echo "✔ $SAL" || { echo "✘ no se pudo dibujar"; exit 1; }
