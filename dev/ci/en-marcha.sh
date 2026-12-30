#!/usr/bin/env bash
# Pruebas EN VIVO de Irokai 3: Hyprland e Irokai Shell (Quickshell) de verdad (dentro de la VM de la CI, dev/ci/vm.sh), Irokai instalado
# de verdad, y cada función probada como la usaría un cliente. Incluye regresiones de los fallos ya arreglados.
# Salida: una línea por prueba (✔/✘), capturas y registros en $SALIDA (la VM los saca por una carpeta compartida).
# Uso (como usuario normal, dentro de una sesión sin Hyprland): dev/ci/en-marcha.sh
set -uo pipefail
REPO="$(cd "$(dirname "$0")/../.." && pwd)"
export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-$(mktemp -d)}"; chmod 700 "$XDG_RUNTIME_DIR"
export IROKAI_PRUEBAS=1   # modo pruebas (estado aislado)
SALIDA="${SALIDA:-$(mktemp -d)}"; mkdir -p "$SALIDA/capturas"; LOG="$SALIDA/registros"; mkdir -p "$LOG"
ST="$HOME/.local/state/irokai"; I="$HOME/.local/bin/irokai"; export ST I   # (las pruebas van en otro bash: sin export, "$I" llegaba vacío)
n_ok=0; n_mal=0; MALAS=()
ok()  { n_ok=$((n_ok + 1)); echo "  ✔ $*"; }
mal() { n_mal=$((n_mal + 1)); MALAS+=("$*"); echo "  ✘ $*"; }
seccion() { echo; echo "── $*"; }
# prueba "nombre" 'comando…'  → ✔ si el comando acaba bien (máx. 60 s)
prueba() { local n="$1"; shift; if timeout 60 bash -c "$*" >>"$LOG/pruebas.log" 2>&1; then ok "$n"; else mal "$n"; fi; }
esperar() { local i; for i in $(seq "${2:-40}"); do eval "$1" >/dev/null 2>&1 && return 0; sleep 0.5; done; return 1; }
captura() { command -v grim >/dev/null && grim "$SALIDA/capturas/$1.png" 2>/dev/null; }
export SALIDA LOG REPO; export -f captura   # REPO too: tests run in «bash -c» and the mouse test looked for /dev/ci/raton.sh
mpv_estado() { ps -o stat= -C mpvpaper 2>/dev/null | head -1 | tr -d ' '; }
blur() { hyprctl getoption decoration:blur:enabled 2>/dev/null | head -1 | awk '{print $NF}'; }
export -f blur
sin_errores() { [ -z "$(hyprctl configerrors | grep -v '^\s*$')" ]; }
export -f sin_errores

seccion "Arranque"
CARD="$(ls /dev/dri/card* 2>/dev/null | head -1)"
[ -n "$CARD" ] && ok "gráfica virtual $CARD ($(ls /dev/dri | tr '\n' ' '))" || { mal "no hay /dev/dri"; exit 1; }
export LIBSEAT_BACKEND=seatd
# bus de sesión (notificaciones, Mpris, portal): la VM no tiene sesión de usuario de systemd
[ -n "${DBUS_SESSION_BUS_ADDRESS:-}" ] || export DBUS_SESSION_BUS_ADDRESS="$(dbus-daemon --session --fork --print-address 1)"
sudo() { :; }; export -f sudo
bash "$REPO/install.sh" --sin-paquetes --si </dev/null > "$LOG/instalar.log" 2>&1 && ok "install.sh" || { mal "install.sh"; tail -15 "$LOG/instalar.log"; }

WAYLAND_DISPLAY= Hyprland > "$LOG/hyprland-salida.log" 2>&1 &
esperar 'ls "$XDG_RUNTIME_DIR"/hypr/*/.socket.sock' 60 || { mal "Hyprland no arranca"
    for f in "$XDG_RUNTIME_DIR"/hypr/*/hyprland.log; do grep -aiE "err|fail|crit" "$f" | tail -30 | sed 's/^/    hypr: /'; done
    for f in "$HOME"/.cache/hyprland/hyprlandCrashReport*.txt; do sed -n 1,25p "$f" | sed 's/^/    crash: /'; done
    exit 1; }
HYPRLAND_INSTANCE_SIGNATURE="$(basename "$(dirname "$(ls "$XDG_RUNTIME_DIR"/hypr/*/.socket.sock | head -1)")")"; export HYPRLAND_INSTANCE_SIGNATURE
export WAYLAND_DISPLAY="$(ls "$XDG_RUNTIME_DIR" | grep -E '^wayland-[0-9]+$' | head -1)"
ok "Hyprland $(hyprctl version -j | python3 -c 'import sys,json;print(json.load(sys.stdin)["tag"])')"
prueba "configuración de Irokai sin errores" 'sin_errores'

# Irokai 3: el escritorio es Irokai Shell (lo arranca «irokai _escritorio», como el autostart)
"$I" _escritorio > "$LOG/shell.log" 2>&1 &
QS() { qs -c irokai ipc call "$@"; }; export -f QS
esperar 'QS panel estado' 90 && ok "Irokai Shell en marcha (Quickshell $(qs --version | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' | head -1))" || { mal "Irokai Shell no responde"; tail -30 "$LOG/shell.log"; }
# errores de QML nuevos desde una línea del registro: errores_qml <línea>
errores_qml() { tail -n +"$(( $1 + 1 ))" "$LOG/shell.log" | grep -E "ERROR|TypeError|ReferenceError|is not defined|Cannot read" | grep -v "notifications" | head -5; }
export -f errores_qml; export LOG
sleep 3

seccion "Contrato y diagnóstico"
python3 "$REPO/share/contrato.py" > "$LOG/contrato.log" 2>&1 && ok "prueba de contrato" || { mal "prueba de contrato"; grep '✘' "$LOG/contrato.log"; }
"$I" diagnostico > "$LOG/diagnostico.log" 2>&1
if grep -q '✘' "$LOG/diagnostico.log"; then mal "diagnóstico con problemas"; grep -A1 '✘' "$LOG/diagnostico.log" | sed 's/^/    /'; else ok "diagnóstico sin problemas"; fi
grep '!' "$LOG/diagnostico.log" | sed 's/^/    aviso: /'
prueba "Centro: estado en JSON válido con todas las estéticas" '"$HOME/.local/bin/irokai" _centro-json | python3 -c "import sys,json;d=json.load(sys.stdin);assert len(d[\"estilos\"])>=10 and d[\"atajos\"]"'
prueba "aviso de actualización: el Centro lo enseña mientras haya versión nueva" 'echo 9.9.9 > "$HOME/.local/state/irokai/.actualizacion"; "$HOME/.local/bin/irokai" _centro-json | python3 -c "import sys,json;assert json.load(sys.stdin)[\"actualizacion\"]==\"9.9.9\""; r=$?; rm -f "$HOME/.local/state/irokai/.actualizacion"; exit $r'
prueba "atajos sin teclas F: Super+Alt+P y Super+N existen" 'hyprctl binds -j | python3 -c "import sys,json;k={(x[\"modmask\"],x[\"key\"]) for x in json.load(sys.stdin)};assert (72,\"P\") in k and (64,\"N\") in k"'

# regresión 26/10/2026: el visualizador tapado por ventanas translúcidas disparaba la GPU con música → widgets solo con el escritorio a la vista
widgets() { hyprctl layers | grep -c "namespace: irokai-widgets"; }; export -f widgets
# (vuelven 1,2 s después de quedar a la vista, + 0,2 s de margen: la VM dibuja por software, se espera de sobra)
capas() { echo "[$1] $(hyprctl layers | grep -oE "namespace: [a-z-]+" | sort | uniq -c | tr -s " " | tr "\n" ";")" >&2; }; export -f capas
# instalación desde una TTY: los widgets iniciales se ponen al iniciar sesión (irokai _arranque); se espera a que terminen
esperar '[ "$(widgets)" -gt 0 ]' 60 && ok "widgets de serie en el escritorio (reloj, sistema, tiempo, música)" || mal "widgets de serie en el escritorio"
prueba "widgets del escritorio: se ocultan con una ventana encima y vuelven al cerrarla" 'hyprctl dispatch "hl.dsp.focus({ workspace = 9 })"; sleep 3; capas vacio; [ "$(widgets)" -gt 0 ] || exit 1; kitty sleep 4 & sleep 2; capas ventana; [ "$(widgets)" = 0 ] || exit 2; wait; sleep 3; capas cerrada; [ "$(widgets)" -gt 0 ] || exit 3'
# cambiar rápido de escritorio no los enciende y apaga en cada paso (picos de GPU): vuelven solo tras ~1,2 s a la vista
prueba "widgets: al pasar rápido por un escritorio vacío no se encienden" 'kitty sleep 4 & sleep 1.5; hyprctl dispatch "hl.dsp.focus({ workspace = 8 })"; sleep 0.5; n=$(widgets); hyprctl dispatch "hl.dsp.focus({ workspace = 9 })"; wait; [ "$n" = 0 ]'

# Centro (Super+M): cada pestaña se abre sin errores de QML
prueba "Centro: todas las pestañas sin errores" 'l0=$(wc -l < "$LOG/shell.log"); for p in inicio estetica apariencia widgets ajustes arranque atajos perfiles bienvenida editor; do QS panel abrir centro $p; sleep 1.2; done; QS panel cerrar; sleep 1; [ -z "$(errores_qml $l0)" ]'
prueba "Super+Shift+E pone los widgets en modo edición" 'grep -E "SHIFT \+ E\"" "$HOME/.config/hypr/config/irokai-atajos.lua" | grep -q "widgets editar"'
prueba "un ajuste del escritorio se guarda (luz nocturna)" 'QS pantalla luzNocturna si; sleep 1.5; grep -q "\"luzNocturna\": *true" "$HOME/.config/irokai/shell.json"; r=$?; QS pantalla luzNocturna no; exit $r'

seccion "Fondos y estéticas"
WALLS="$("$I" _carpeta-fondos)"
F1="$(find "$WALLS" -path "$WALLS/animados" -prune -o -type f -name '*.png' -print | sort | head -1)"
CAT="$(basename "$(dirname "$F1")")"
"$I" fondo "$F1" >/dev/null 2>&1; sleep 4
prueba "poner un fondo: Irokai Shell muestra la copia a tamaño de pantalla" '[[ "$(QS fondo actual "")" == *"/.cache/irokai/pantalla/"* ]]'
prueba "poner un fondo aplica una estética" '[ -s "$HOME/.local/state/irokai/estilo" ]'
prueba "colores del fondo en la terminal (kitty)" '[ -n "$(find "$HOME/.config/kitty/themes/noctalia.conf" -mmin -2 2>/dev/null)" ]'
prueba "colores del fondo en los bordes de Hyprland" '[ -n "$(find "$HOME/.config/hypr/noctalia.lua" -mmin -2 2>/dev/null)" ]'
prueba "bienvenida de la terminal generada" 'ls "$HOME"/.config/fastfetch/*.png'
captura escritorio-fondo
antes="$(cat "$ST/fondo")"; "$I" fondo siguiente >/dev/null 2>&1; sleep 3
prueba "Super+N: otro fondo de la misma carpeta" '[ "$(cat "$HOME/.local/state/irokai/fondo")" != "'"$antes"'" ] && [[ "$(cat "$HOME/.local/state/irokai/fondo")" == *"/'"$CAT"'/"* ]]'
OTRA="$("$I" estilo lista 2>/dev/null | awk '{print $1}' | grep -vx "$(cat "$ST/estilo")" | grep -vx animados | head -1)"
"$I" estilo "$OTRA" >/dev/null 2>&1; sleep 4
prueba "cambiar de estética ($OTRA)" '[ "$(cat "$HOME/.local/state/irokai/estilo")" = "'"$OTRA"'" ]'
prueba "configuración sin errores tras cambiar de estética" 'sin_errores'

seccion "Fondos animados (y regresiones del modo juego)"
ANIM="$WALLS/animados"; V1="$(ls "$ANIM"/*.mp4 2>/dev/null | head -1)"
if [ -n "$V1" ]; then
    "$I" modo normal >/dev/null 2>&1; "$I" animado "$V1" >/dev/null 2>&1
    esperar '[ -n "$(mpv_estado)" ]' 20 && ok "fondo animado: mpvpaper reproduce" || mal "fondo animado: mpvpaper no arranca"
    esperar 'hyprctl layers | grep -q mpvpaper' 30 && ok "fondo animado: capa mpvpaper en Hyprland" || { mal "fondo animado: capa mpvpaper en Hyprland"; hyprctl layers | grep namespace | sed 's/^/    /'; }
    sleep 1; captura escritorio-animado
    "$I" modo juego >/dev/null 2>&1; sleep 1
    prueba "modo juego congela el vídeo" '[[ "$(ps -o stat= -C mpvpaper | head -1)" == T* ]]'
    "$I" fondo "$F1" >/dev/null 2>&1; sleep 2
    prueba "regresión: fondo fijo en modo juego cierra el vídeo congelado" '! pgrep -x mpvpaper'
    "$I" animado "$V1" >/dev/null 2>&1; sleep 2
    prueba "animado elegido en modo juego no se reproduce" '! pgrep -x mpvpaper'
    "$I" modo normal >/dev/null 2>&1
    esperar 'pgrep -x mpvpaper' 20 && ok "al volver al modo normal, el animado arranca" || mal "al volver al modo normal, el animado no arranca"
    "$I" animado parar >/dev/null 2>&1; sleep 2
    prueba "quitar el fondo animado" '! pgrep -x mpvpaper && [ ! -f "$HOME/.local/state/irokai/animado" ]'
else
    mal "no hay vídeos en $ANIM para probar"
fi
# (the copy is <folder>/<whole name>.mp4 since 3.1: two videos with the same name used to share one)
# copias ligeras: un vídeo 4K y un GIF se convierten (pantalla y 30 fps como máximo)
ffmpeg -loglevel error -f lavfi -i testsrc=size=3840x2160:rate=24 -t 2 -c:v libx264 -preset ultrafast -pix_fmt yuv420p "$ANIM/prueba-4k.mp4"
magick -size 320x180 -delay 10 xc:red xc:blue xc:green -loop 0 "$ANIM/prueba.gif"
# (the copy starts with the video, once the wallpaper's effect ends: changing before that cancels it, on purpose)
"$I" animado "$ANIM/prueba-4k.mp4" >/dev/null 2>&1; esperar 'ls "$HOME/.cache/irokai/animados/animados/" | grep -q "^prueba-4k"' 40; "$I" animado "$ANIM/prueba.gif" >/dev/null 2>&1
esperar '[ -s "$HOME/.cache/irokai/animados/animados/prueba-4k.mp4.mp4" ] && [ -s "$HOME/.cache/irokai/animados/animados/prueba.gif.mp4" ]' 240 \
    && ok "copias ligeras de un vídeo 4K y de un GIF" || mal "copias ligeras de un vídeo 4K y de un GIF"
prueba "la copia del 4K es de la resolución de la pantalla (o menos)" '[ "$(ffprobe -v error -select_streams v:0 -show_entries stream=width -of csv=p=0 "$HOME/.cache/irokai/animados/animados/prueba-4k.mp4.mp4")" -le 1920 ]'
"$I" animado parar >/dev/null 2>&1; rm -f "$ANIM/prueba-4k.mp4" "$ANIM/prueba.gif"

seccion "Rendimiento y modos"
"$I" rendimiento alto >/dev/null 2>&1; sleep 1;        prueba "rendimiento alto: desenfoque activado" '[ "$(blur)" = true ]'
"$I" rendimiento equilibrado >/dev/null 2>&1; sleep 1; prueba "rendimiento equilibrado: sin desenfoque" '[ "$(blur)" = false ]'
"$I" rendimiento ligero >/dev/null 2>&1; sleep 1;      prueba "rendimiento ligero: sin desenfoque" '[ "$(blur)" = false ]'
"$I" rendimiento alto >/dev/null 2>&1
"$I" modo juego >/dev/null 2>&1; sleep 1
prueba "modo juego: sin desenfoque y animaciones mínimas" '[ "$(blur)" = false ] && grep -q "\"minima\"" "$HOME/.config/hypr/config/irokai/ajustes.lua"'
"$I" modo ahorro >/dev/null 2>&1; sleep 1
prueba "modo ahorro: efectos en nivel ligero" '[ "$(cat "$HOME/.local/state/irokai/.nivel")" = ligero ]'
"$I" modo normal >/dev/null 2>&1; sleep 1
prueba "modo normal: vuelven los efectos" '[ "$(cat "$HOME/.local/state/irokai/modo")" = normal ] && [ "$(blur)" = true ] && ! grep -q "\"minima\"" "$HOME/.config/hypr/config/irokai/ajustes.lua"'
"$I" rendimiento auto >/dev/null 2>&1
for a in rebote dramatica suave auto; do "$I" animaciones "$a" >/dev/null 2>&1; done
prueba "estilos de animación: se aplican sin errores de configuración" 'sin_errores'
"$I" sonidos todo >/dev/null 2>&1
prueba "sonidos de ventanas activables" 'grep -q "IROKAI_SONIDOS    = true" "$HOME/.config/hypr/config/irokai/ajustes.lua"'
"$I" sonidos normal >/dev/null 2>&1

seccion "Ventanas"
kitty --class irokai-prueba >/dev/null 2>&1 &
if esperar 'hyprctl clients -j | grep -q irokai-prueba' 30; then
    ok "abrir una ventana (kitty)"
    hyprctl dispatch 'hl.dsp.focus({ window = "class:irokai-prueba" })' >/dev/null 2>&1; sleep 1
    "$I" minimizar >/dev/null 2>&1; sleep 1
    prueba "minimizar (Super+Alt+↓)" 'hyprctl clients -j | python3 -c "import sys,json;c=[x for x in json.load(sys.stdin) if x[\"class\"]==\"irokai-prueba\"];assert c and c[0][\"workspace\"][\"name\"]==\"special:minimizadas\""'
    "$I" restaurar >/dev/null 2>&1; sleep 1
    prueba "restaurar (Super+Alt+↑)" 'hyprctl clients -j | python3 -c "import sys,json;c=[x for x in json.load(sys.stdin) if x[\"class\"]==\"irokai-prueba\"];assert c and not c[0][\"workspace\"][\"name\"].startswith(\"special\")"'
    captura ventana
    pkill -f "class irokai-prueba" 2>/dev/null
else
    mal "abrir una ventana (kitty)"
fi

seccion "Pantalla de inicio de sesión (con un greetd de mentira)"
GS="$XDG_RUNTIME_DIR/greetd-falso.sock"; GL="$LOG/greetd-falso.log"; : > "$GL"
python3 "$REPO/dev/greetd-falso.py" "$GS" "$GL" & GF=$!
sleep 0.5
GREETD_SOCK="$GS" IROKAI_GREETER_DATOS="$HOME/.cache/irokai" qs -p "$REPO/shell/greeter.qml" > "$LOG/greeter.log" 2>&1 & GQ=$!
sleep 6; captura inicio-sesion
# greetd is only asked on Enter; the first keys of a fresh wtype keyboard got lost, so warm it up with a harmless key
for _ in 1 2 3; do wtype -k BackSpace; sleep 1; wtype "malo"; wtype -k Return; sleep 2; grep -q '"malo"' "$GL" && break; done
prueba "inicio de sesión: contraseña mala rechazada" 'grep -q "\"malo\"" "'"$GL"'" && ! grep -q start_session "'"$GL"'"'
wtype "irokai"; wtype -k Return; sleep 3
prueba "inicio de sesión: contraseña buena abre la sesión elegida" 'grep -q "\"start_session\"" "'"$GL"'" && grep -q hyprland "'"$GL"'"'
prueba "inicio de sesión: la pantalla se cierra al entrar" '! kill -0 '"$GQ"' 2>/dev/null'
kill "$GQ" "$GF" 2>/dev/null
# poner y quitar de verdad (la VM es desechable): config de greetd cambiada, copia guardada y vuelta exacta
if [ -f /etc/greetd/config.toml ]; then
    cp /etc/greetd/config.toml "$LOG/greetd-antes.toml"
    command sudo bash "$REPO/share/inicio-sesion/instalar.sh" activar "$USER" "$REPO" > "$LOG/inicio-sesion.log" 2>&1
    prueba "inicio de sesión: se pone (greetd apunta a Irokai y guarda la orden de antes)" 'grep -q irokai-greeter-session /etc/greetd/config.toml && [ -s /etc/irokai-greeter/anterior ] && [ -f /usr/share/irokai-greeter/shell/greeter.qml ]'
    # red de seguridad: si la de Irokai no arranca, se abre la anterior
    mkdir -p "$HOME/hypr-roto"; printf '#!/bin/sh\nexit 1\n' > "$HOME/hypr-roto/Hyprland"; chmod +x "$HOME/hypr-roto/Hyprland"
    command sudo sh -c "echo 'echo LA-ANTERIOR' > /etc/irokai-greeter/anterior"
    prueba "inicio de sesión: si falla, abre la pantalla de antes" '[ "$(PATH="$HOME/hypr-roto:$PATH" /usr/local/bin/irokai-greeter-session)" = LA-ANTERIOR ]'
    command sudo bash "$REPO/share/inicio-sesion/instalar.sh" desactivar >> "$LOG/inicio-sesion.log" 2>&1
    prueba "inicio de sesión: se quita y greetd queda exactamente como estaba" 'cmp -s /etc/greetd/config.toml "'"$LOG/greetd-antes.toml"'" && [ ! -e /usr/local/bin/irokai-greeter-session ]'
else
    mal "no hay /etc/greetd/config.toml en la VM"
fi

seccion "Paneles de Irokai (capturas en capturas/)"
"$I" _pantalla >/dev/null 2>&1   # lo que hace el arranque de sesión: copias, miniaturas y tarjetas del selector
# (the old "cards" were Noctalia's picker; Irokai Shell's picker draws from the 480 px thumbnails)
prueba "miniaturas del selector generadas antes de abrirlo" '[ "$(find "$HOME/.cache/irokai/miniaturas" -name "*.jpg" 2>/dev/null | wc -l)" -ge 10 ]'
for p in centro fondos hoy sistema lanzador rapidos rueda atajos vista sesion notificaciones; do
    l0=$(wc -l < "$LOG/shell.log")
    QS panel abrir "$p" "" >/dev/null 2>&1; sleep 2.5; captura "panel-$p"
    abierto="$(QS panel estado)"; QS panel cerrar >/dev/null 2>&1; sleep 1
    err="$(errores_qml "$l0")"
    if [ "$abierto" = "$p" ] && [ -z "$err" ]; then ok "abre $p sin errores"; else mal "$p (abierto: «$abierto»)"; echo "$err" | sed 's/^/    /'; fi
done
for v in carrusel panal; do QS panel abrir fondos "$v" >/dev/null 2>&1; sleep 3; captura "selector-$v"; QS panel cerrar >/dev/null 2>&1; sleep 1; done
# Cada ajuste del esquema EN VIVO: cada opción y los extremos de cada número, sin errores de QML (Esquema.js)
l0=$(wc -l < "$LOG/shell.log")
QS ajuste esquema 2>/dev/null | python3 -c '
import json, sys
for e in json.load(sys.stdin):
    t = e["tipo"]
    if t == "op": vals = [o[0] for o in e["ops"]]
    elif t == "num": vals = [e["min"], e["max"]]
    elif t == "si": vals = [not e["def"], e["def"]]
    else: continue
    for v in vals: print(e["k"], json.dumps(v))' > "$LOG/ajustes-recorrido.txt"
n=0; malos=0
while read -r k v; do r="$(QS ajuste poner "$k" "$v")"; [[ "$r" == ok* ]] || { malos=$((malos + 1)); echo "  ✘ $k=$v → $r"; }; n=$((n + 1)); sleep 0.08; done < "$LOG/ajustes-recorrido.txt"
sleep 1; QS ajuste restablecer todo >/dev/null
[ "$n" -gt 50 ] && [ "$malos" -eq 0 ] && [ -z "$(errores_qml $l0)" ] && ok "esquema en vivo: $n valores de ajustes sin errores" \
    || { mal "esquema en vivo ($n valores, $malos rechazados)"; errores_qml $l0 | head -8; }
# Perfiles (escritorios guardados): guardar, cambiar algo, volver a ponerlo; compartir e importar un .irokai
QS ajuste poner radio 5 >/dev/null; QS ajuste poner barraPiezas '{"izq":["logo"],"centro":["reloj"],"der":["sistema"]}' >/dev/null; sleep 0.6
"$I" perfil guardar prueba-ci >/dev/null 2>&1
QS ajuste restablecer todo >/dev/null; sleep 0.6
prueba "perfil: al ponerlo vuelve el escritorio guardado" '"$I" perfil poner prueba-ci >/dev/null 2>&1; sleep 2; [ "$(QS ajuste obtener radio)" = 5 ] && QS ajuste obtener barraPiezas | grep -q "\"centro\":\[\"reloj\"\]"'
prueba "perfil: vista previa al guardarlo" '[ -s "$HOME/.config/irokai/perfiles/prueba-ci/vista.jpg" ]'
prueba "perfil: compartir (.irokai) e importar" '"$I" perfil exportar prueba-ci "$HOME/prueba.irokai" >/dev/null && "$I" perfil importar "$HOME/prueba.irokai" "importado-ci" >/dev/null && "$I" perfil lista | grep -qx "importado-ci"'
QS ajuste restablecer todo >/dev/null; "$I" perfil borrar prueba-ci >/dev/null 2>&1; "$I" perfil borrar importado-ci >/dev/null 2>&1
# ── Estrés: repetir y hacerlo rápido (lo que hace una persona impaciente) ──
l0=$(wc -l < "$LOG/shell.log"); N=$(pgrep -f "^qs -c irokai" | head -1); m0=$(awk '/VmRSS/{print int($2/1024)}' /proc/$N/status)
for i in $(seq 3); do for p in centro rapidos lanzador hoy fondos rueda sistema atajos vista sesion notificaciones letras; do QS panel alternar "$p" "" >/dev/null; done; done
QS panel cerrar >/dev/null; sleep 1
prueba "estrés: 36 paneles abiertos y cerrados seguidos, sin errores y sin quedarse ninguno abierto" '[ -z "$(errores_qml '$l0')" ] && [ "$(QS panel estado)" = "" -o "$(QS panel estado)" = ninguno ]'
l0=$(wc -l < "$LOG/shell.log")
for i in $(seq 15); do QS ajuste poner dockTam $((30 + i * 2)) >/dev/null; QS ajuste poner barraFlotante $([ $((i % 2)) = 0 ] && echo true || echo false) >/dev/null; QS ajuste poner panelAnim '"muelle"' >/dev/null; QS ajuste poner radio $i >/dev/null; done
QS ajuste restablecer todo >/dev/null; sleep 1.5
prueba "estrés: 60 cambios de ajustes en ráfaga, sin errores y bien guardados" '[ -z "$(errores_qml '$l0')" ] && python3 -c "import json; d=json.load(open(\"$HOME/.config/irokai/shell.json\")); assert d[\"dockTam\"]==46 and d[\"radio\"]==18"'
"$I" perfil guardar estres-a >/dev/null 2>&1; QS ajuste poner radio 3 >/dev/null; sleep 0.5; "$I" perfil guardar estres-b >/dev/null 2>&1
for i in $(seq 4); do "$I" perfil poner estres-a >/dev/null 2>&1 & pa=$!; "$I" perfil poner estres-b >/dev/null 2>&1; wait "$pa"; done   # wait con pid: sin él esperaba también al MPRIS de mentira y se colgaba
"$I" perfil poner estres-b >/dev/null 2>&1; sleep 1.5
prueba "estrés: perfiles puestos a la vez y seguidos acaban en el último" '[ "$(QS ajuste obtener radio)" = 3 ]'
"$I" perfil borrar estres-a >/dev/null 2>&1; "$I" perfil borrar estres-b >/dev/null 2>&1; QS ajuste restablecer todo >/dev/null
# Arrancar el escritorio varias veces a la vez (autostart + un atajo + la red de seguridad): solo puede quedar uno
for i in 1 2 3; do ( setsid "$I" _escritorio >/dev/null 2>&1 < /dev/null & ); done; sleep 4
prueba "estrés: arrancarlo 3 veces a la vez deja UN solo escritorio" '[ "$(pgrep -fc "^qs -c irokai")" = 1 ] && QS panel estado >/dev/null'
# Si se cae, vuelve solo (el vigilante), y no arranca Noctalia por una sola caída
echo "  · antes de matarlo: vigilantes=$(pgrep -fc "irokai _(escritorio|noctalia)") qs=$(pgrep -fc "^qs -c irokai") estado=$(ls "$HOME/.local/state/irokai" 2>/dev/null | tr "\n" " " | cut -c1-200)"
pkill -9 -f "^qs -c irokai"; esperar 'QS panel estado >/dev/null 2>&1' 30 && ok "estrés: tras matarlo, el escritorio vuelve solo" || mal "estrés: tras matarlo no volvió"
sleep 2; prueba "estrés: sin procesos huérfanos de escritorios anteriores (nmcli monitor)" '[ "$(pgrep -fc "^nmcli monitor$")" -le 1 ]'
prueba "estrés: una caída no arranca Noctalia" '! pgrep -x noctalia >/dev/null'
N=$(pgrep -f "^qs -c irokai" | head -1); sleep 2
m1=$(awk '/VmRSS/{print int($2/1024)}' /proc/$N/status 2>/dev/null); echo "  · memoria del escritorio: antes del estrés $m0 MB, tras reiniciarlo $m1 MB" | tee -a "$SALIDA/carga.txt"
# Captura con editor (Super+Shift+S): congela, elige zona, dibuja y guarda (sin ratón: «captura probar»)
# same folder as Captura.qml: the system's Pictures folder (~/Pictures in an English VM), else ~/Imágenes
CAPS="$(d="$(xdg-user-dir PICTURES 2>/dev/null)"; { [ -n "$d" ] && [ "$d" != "$HOME" ]; } || d="$HOME/Imágenes"; [ -d "$d" ] || { [ -d "$HOME/Pictures" ] && d="$HOME/Pictures"; }; printf %s "$d/Capturas")"
l0=$(wc -l < "$LOG/shell.log"); rm -rf "$CAPS"
QS captura editar >/dev/null; sleep 2.5; captura editor-captura
prueba "captura: el editor se abre sobre la pantalla congelada" '[ "$(QS captura estado)" = editando ] && hyprctl layers | grep -q "namespace: irokai-captura"'
QS captura probar 100 100 400 250 >/dev/null; sleep 3
prueba "captura: guarda la zona con lo dibujado (PNG del tamaño elegido) y cierra el editor" 'f=$(ls "'"$CAPS"'/"*.png | head -1); [ -n "$f" ] && magick identify "$f" | grep -q " PNG " && [ "$(QS captura estado)" = libre ] && [ -z "$(errores_qml '$l0')" ]'
QS captura editar >/dev/null; sleep 2; QS panel cerrar >/dev/null; sleep 1
prueba "captura: Esc/cerrar sale sin guardar nada más" '[ "$(ls "'"$CAPS"'/"*.png | wc -l)" = 1 ] && [ "$(QS captura estado)" = libre ]'
prueba "Super+Tab salta una sola vez de escritorio (sin rebote)" 'hyprctl dispatch "hl.dsp.focus({ workspace = 3 })"; kitty --class prueba-a sleep 40 & ka=$!; sleep 3; hyprctl dispatch "hl.dsp.focus({ workspace = 1 })"; kitty --class prueba-b sleep 40 & kb=$!; sleep 3; ( for _ in $(seq 80); do hyprctl activeworkspace -j | grep -m1 -oE "\"id\": *[0-9]+" | grep -oE "[0-9]+"; sleep 0.04; done | uniq | tr "\n" " " > /tmp/saltos ) & sp=$!; sleep 0.3; QS cambiador siguiente; sleep 0.8; QS cambiador soltar; wait $sp; kill $ka $kb; echo "saltos: $(cat /tmp/saltos)" >&2; [ "$(cat /tmp/saltos)" = "1 3 " ]'
prueba "grabar: la pieza de la barra sabe cuándo se graba" 'sleep 30 & sp=$!; echo $sp > ~/.local/state/irokai/.grabando; QS grabacion empezar >/dev/null; sleep 3; e1=$(QS grabacion estado); kill $sp; rm -f ~/.local/state/irokai/.grabando; sleep 3; [[ "$e1" == grabando* ]] && [ "$(QS grabacion estado)" = parada ]'
prueba "lanzador: modo emoji en español («.corazon»)" 'l0=$(wc -l < "$LOG/shell.log"); QS panel abrir lanzador ".corazon"; sleep 2; captura lanzador-emoji; QS panel cerrar; [ -z "$(errores_qml $l0)" ]'
# Todas las piezas de la barra a la vez (y una que no existe: se ignora sin romper nada)
l0=$(wc -l < "$LOG/shell.log")
QS ajuste poner barraPiezas '{"izq":["logo","app","escritorios","musica","lanzador","inventada"],"centro":["reloj"],"der":["privacidad","tiempo","cpu","ram","temperatura","luz","captura","notificaciones","bandeja","sistema","teclado","microfono","separador","apagar"]}' >/dev/null
sleep 2; captura barra-todas-las-piezas
[ -z "$(errores_qml $l0)" ] && ok "barra con todas las piezas, sin errores" || { mal "barra con todas las piezas"; errores_qml $l0; }
QS ajuste poner rapidosBotones ' ["luz","cafeina","juego","ahorro","captura","fondos","grabar","tema","color","portapapeles","widgets","look","monitor","bloquear","inventado"]' >/dev/null
QS panel abrir rapidos "" >/dev/null; sleep 1.5; captura rapidos-todos-los-botones; QS panel cerrar >/dev/null
[ -z "$(errores_qml $l0)" ] && ok "ajustes rápidos con todos los botones, sin errores" || { mal "ajustes rápidos con todos los botones"; errores_qml $l0; }
QS ajuste restablecer rapidosBotones >/dev/null
# Widgets: todos los tipos con opciones que no son las de serie (bordes, tonos, giro, gráficas, red, rejilla…)
l0=$(wc -l < "$LOG/shell.log"); hyprctl dispatch "hl.dsp.focus({ workspace = 9 })" >/dev/null; QS ajuste poner widgetsRejilla 24 >/dev/null
QS ajuste poner widgets ' [{"tipo":"barras","variante":"espejo","borde":"arriba","bandas":64,"color":"degradado","soloConMusica":false},{"tipo":"barras","variante":"onda","borde":"izquierda","soloConMusica":false},{"tipo":"barras","variante":"picos","x":0.5,"y":0.9,"soloConMusica":false},{"tipo":"barras","variante":"anillo","borde":"abajo","x":0.3,"y":0.45,"alto":120,"soloConMusica":false},{"tipo":"dia","x":0.2,"y":0.25,"letra":"Michroma","peso":"negrita","idioma":"en","kanji":false,"colorTexto":"acento"},{"tipo":"sistema","variante":"grafica","x":0.8,"y":0.3,"gpu":true,"red":true,"tono":"terciario"},{"tipo":"sistema","variante":"barras","x":0.8,"y":0.6,"red":true,"disco":true},{"tipo":"reloj","variante":"analogico","x":0.5,"y":0.4,"segundos":true,"rotacion":-10,"tono":"secundario"},{"tipo":"tiempo","x":0.35,"y":0.7,"dias":3,"fondo":false,"minimas":true,"sol":true},{"tipo":"tiempo","variante":"horas","x":0.15,"y":0.4,"horas":8},{"tipo":"tiempo","variante":"minimal","x":0.7,"y":0.45},{"tipo":"musica","x":0.6,"y":0.7,"soloConMusica":false,"caratulaFondo":true},{"tipo":"musica","variante":"vertical","x":0.9,"y":0.5,"soloConMusica":false,"progreso":true},{"tipo":"musica","variante":"compacta","x":0.5,"y":0.95,"soloConMusica":false,"espectro":false,"escala":1.3},{"tipo":"disco","x":0.9,"y":0.85,"todos":true},{"tipo":"bateria","x":0.1,"y":0.9},{"tipo":"mundo","x":0.6,"y":0.4},{"tipo":"apps","x":0.4,"y":0.8},{"tipo":"tareas","x":0.3,"y":0.3,"uid":"prueba"},{"tipo":"saludo","x":0.5,"y":0.08,"nombre":"Prueba","tamano":32},{"tipo":"calendario","x":0.1,"y":0.6,"tono":"terciario","semanas":true,"eventos":4},{"tipo":"reloj","variante":"moderno","x":0.45,"y":0.15,"segundos":true,"ciudadExtra":"Tokio","zonaExtra":9},{"tipo":"reloj","variante":"clasico","x":0.3,"y":0.85,"tono":"secundario"},{"tipo":"imagen","variante":"polaroid","x":0.65,"y":0.2,"imagenRuta":"/no/existe.png","pie":"Kioto 2026"},{"tipo":"imagen","variante":"panoramica","x":0.4,"y":0.55,"imagenCarpeta":"/usr/share/pixmaps","cada":5,"aleatorio":true}]' >/dev/null
sleep 4; captura widgets-opciones
QS panel abrir imagenes 10 >/dev/null; sleep 1.5; captura selector-imagenes; QS panel cerrar >/dev/null
QS panel abrir centro widgets >/dev/null; sleep 1.5; captura centro-widgets-opciones; QS panel cerrar >/dev/null
[ -z "$(errores_qml $l0)" ] && ok "widgets con todas sus opciones (bordes, tonos, giro, gráficas, red, rejilla), sin errores" || { mal "widgets con todas sus opciones"; errores_qml $l0; }
QS ajuste restablecer widgets >/dev/null; QS ajuste restablecer widgetsRejilla >/dev/null
# Traer los widgets de Irokai 2 (Noctalia): barras arriba en espejo y el reloj «Día»
printf '[desktop_widgets]\n[desktop_widgets.widget.a]\ncx = 960.0\ncy = 0.0\nbox_width = 1888.0\nbox_height = 300.0\nplacement_width = 1920.0\nplacement_height = 1080.0\nrotation = 3.14159\ntype = "audio_visualizer"\n[desktop_widgets.widget.a.settings]\nmirrored = true\nbands = 24\n[desktop_widgets.widget.b]\ncx = 300.0\ncy = 330.0\nplacement_width = 1920.0\nplacement_height = 1080.0\ntype = "irokai/escritorio:reloj"\n[desktop_widgets.widget.b.settings]\ndiseno = "dia"\nletra_dia = "Michroma"\n' > /tmp/noct-widgets.toml
l0=$(wc -l < "$LOG/shell.log")
prueba "traer los widgets de Irokai 2 (Noctalia)" "\"$I\" widgets importar /tmp/noct-widgets.toml && QS widgets lista | grep -q '\"borde\":\"arriba\"' && QS widgets lista | grep -q Michroma"
sleep 3; captura widgets-traidos-de-noctalia; [ -z "$(errores_qml $l0)" ] || { mal "widgets traídos con errores"; errores_qml $l0; }
QS ajuste restablecer widgets >/dev/null
QS ajuste poner barraFlotante true >/dev/null; sleep 1.5; captura barra-todas-las-piezas-islas
QS ajuste restablecer barraPiezas >/dev/null; QS ajuste restablecer barraFlotante >/dev/null
# Capturas de combinaciones: barra en islas con números, dock grande, paneles que crecen, avisos abajo
for c in "barraFlotante true|barraEscritorios \"numeros\"|dockTam 64|radio 4" "barraEscritorios \"kanji\"|barraAlto 40|panelOpacidad 0.95|sombras false" ; do
    IFS='|' read -ra pares <<< "$c"; for p in "${pares[@]}"; do QS ajuste poner ${p%% *} "${p#* }" >/dev/null; done
    sleep 1.5; captura "ajustes-$(echo "$c" | tr -cd 'a-z0-9' | cut -c1-30)"
    QS panel abrir rapidos "" >/dev/null; sleep 1.5; captura "ajustes-rapidos-$(echo "$c" | tr -cd 'a-z0-9' | cut -c1-20)"; QS panel cerrar >/dev/null; sleep 0.5
    QS ajuste restablecer todo >/dev/null; sleep 0.5
done
QS aviso mostrar "Prueba" "Aviso de Irokai" palette >/dev/null 2>&1; sleep 0.6; captura aviso
notify-send -a Prueba "Notificación" "Texto de prueba" 2>/dev/null; sleep 1; captura notificacion
prueba "los avisos de apps llegan al historial" '[ "$(QS notificaciones cuantas)" -ge 1 ]'
# Polkit: una app pide permisos de administrador → sale el diálogo de contraseña de Irokai (en 2.x era de Noctalia)
# (polkit solo acepta agentes de una sesión de logind: en la VM, Hyprland va con seatd y no la hay → se salta)
if ! command -v pkexec >/dev/null || ! loginctl show-session "${XDG_SESSION_ID:-x}" >/dev/null 2>&1; then
    echo "  · polkit: sin sesión de logind en esta prueba, no se comprueba el diálogo"
else
    pkexec true > "$LOG/polkit.log" 2>&1 & PK=$!
    if esperar 'hyprctl layers | grep -q "namespace: irokai-polkit"' 30; then ok "polkit: sale el diálogo de contraseña"; sleep 0.8; captura polkit
    else mal "polkit: no sale el diálogo de contraseña ($(tail -1 "$LOG/polkit.log"))"; fi
    kill "$PK" 2>/dev/null; wait "$PK" 2>/dev/null
    esperar '! hyprctl layers | grep -q "namespace: irokai-polkit"' 20 && ok "polkit: el diálogo se cierra al cancelar" || mal "polkit: el diálogo se queda abierto"
fi
# Música: un reproductor MPRIS de mentira (dev/mpris-falso.py) → el shell lo ve, letras sincronizadas sin errores
python3 "$REPO/dev/mpris-falso.py" "Irokai Lo-Fi" "Atardecer en Kioto" 44 > "$LOG/mpris.log" 2>&1 & MPRIS=$!
esperar '[[ "$(QS musica titulo)" == *"Atardecer en Kioto"* ]]' 30 && ok "música: el escritorio ve lo que suena (MPRIS)" || mal "música: el escritorio no ve el reproductor"
prueba "letras de la canción (Super+Shift+M) sin errores" 'l0=$(wc -l < "$LOG/shell.log"); QS panel abrir letras ""; sleep 6; [ "$(QS panel estado)" = letras ] && [ -z "$(errores_qml $l0)" ]'
captura letras; QS panel cerrar >/dev/null 2>&1
prueba "ajustes rápidos con la música que suena, sin errores" 'l0=$(wc -l < "$LOG/shell.log"); QS panel abrir rapidos ""; sleep 2; [ "$(QS panel estado)" = rapidos ] && [ -z "$(errores_qml $l0)" ]'
captura rapidos-musica; QS panel cerrar >/dev/null 2>&1
prueba "bloquear la sesión (pantalla de bloqueo propia)" 'l0=$(wc -l < "$LOG/shell.log"); QS sesion bloquear; sleep 2; [ "$(QS sesion estado)" = bloqueada ] && [ -z "$(errores_qml $l0)" ]'
captura bloqueo
l0=$(wc -l < "$LOG/shell.log"); QS ajuste poner bloqueoWidgets true >/dev/null; sleep 2; captura bloqueo-con-widgets
[ -z "$(errores_qml $l0)" ] && ok "bloqueo con los widgets del escritorio, sin errores" || { mal "bloqueo con widgets"; errores_qml $l0; }
QS ajuste restablecer bloqueoWidgets >/dev/null
# Si el escritorio se reinicia con la pantalla bloqueada, vuelve bloqueada (antes: «the lockscreen app died», sin contraseña)
pkill -9 -f "^qs -c irokai"; esperar '[ "$(QS sesion estado)" = bloqueada ]' 40 && ok "bloqueo: tras reiniciarse el escritorio sigue bloqueado y pide la contraseña" || mal "bloqueo: tras reiniciarse no volvió a bloquear"
sleep 2; captura bloqueo-tras-reinicio
kill "$MPRIS" 2>/dev/null
# (para desbloquear hace falta la contraseña: la sesión de pruebas se cierra igual al terminar)

# selector: favorito y ocultar (2.1.5)
f1="$(find "$WALLS" -type f -name '*.png' -not -path '*/animados/*' | head -1)"
prueba "favorito y ocultar un fondo" "[ -n '$f1' ] && \"$I\" fondo favorito '$f1' si && grep -qxF '$f1' \"\$HOME/.config/irokai/fondos-favoritos\" && IROKAI_NO_SALTAR=1 \"$I\" fondo ocultar '$f1' && \"$I\" fondo ocultos | grep -qxF '$f1' && ! python3 \"\$(dirname \"\$(readlink -f \"$I\")\")/../share/fondos_lista.py\" \"$WALLS\" /tmp '' | grep -qF '$f1'; r=\$?; \"$I\" fondo mostrar todos >/dev/null; \"$I\" fondo favorito '$f1' no >/dev/null; exit \$r"
# (since 3.0 the locked palette isn't written into .colores, where it used to get stuck: "colores estado" says it)
prueba "bloquear y soltar colores" "export LC_ALL=C.UTF-8; \"$I\" colores bloquear && \"$I\" colores estado | grep -qE '^(bloqueados|locked):' && \"$I\" colores soltar && \"$I\" colores estado | grep -qE '^(del fondo|from the wallpaper)'"
prueba "tema clásico fijo al cambiar de fondo" "\"$I\" estilo nord && sleep 2 && \"$I\" fondo siguiente && sleep 3 && [ \"\$(\"$I\" estilo actual)\" = nord ] && [ \"\$(cat \"\$HOME/.local/state/irokai/.colores\")\" = 'builtin Nord' ] && grep -q '\"#88c0d0\"' \"\$HOME/.cache/irokai/paleta-rapida.json\"; \"$I\" estilo samurai"
# la verdad es el ajuste del escritorio (antes un archivo que el arranque volvía a aplicar: no se veían hasta Super+Shift+E)
"$I" widgets >/dev/null 2>&1; sleep 0.5; prueba "ocultar widgets del escritorio" '[ "$("$I" ajuste ver widgetsOcultos)" = true ]'
"$I" widgets >/dev/null 2>&1; sleep 0.5; prueba "mostrar widgets del escritorio" '[ "$("$I" ajuste ver widgetsOcultos)" = false ] && [ ! -f "$HOME/.local/state/irokai/.widgets-ocultos" ]'

seccion "Ventanas flotantes (Mosaico auto)"
"$I" _mosaico no >/dev/null 2>&1; sleep 2
prueba "mosaico apagado: Hyprland sin errores y la ventana nueva flota" 'sin_errores && { kitty --class irokai-flota sleep 6 & sleep 3; hyprctl clients -j | python3 -c "import sys,json;c=[x for x in json.load(sys.stdin) if x[\"class\"]==\"irokai-flota\"];assert c and c[0][\"floating\"]"; r=$?; wait; exit $r; }'
"$I" _mosaico si >/dev/null 2>&1; sleep 2
prueba "mosaico encendido de nuevo: sin errores" 'sin_errores'

seccion "Grabar pantalla"
VID="$(xdg-user-dir VIDEOS 2>/dev/null || echo "$HOME/Vídeos")/Grabaciones"
"$I" grabar >/dev/null 2>&1; sleep 4; "$I" grabar >/dev/null 2>&1; sleep 2
prueba "grabar y parar deja un vídeo válido" 'f=$(ls -t "'"$VID"'"/*.mp4 | head -1) && [ "$(stat -c %s "$f")" -gt 10000 ] && ffprobe -v error "$f"'

seccion "Pantallas"
"$I" _monitor-evento >/dev/null 2>&1; sleep 2
prueba "evento de monitor: sigue habiendo pantalla y sin errores" '[ "$(hyprctl monitors -j | python3 -c "import sys,json;print(len(json.load(sys.stdin)))")" -ge 1 ] && sin_errores'

seccion "Orquestación"
prueba "dos órdenes a la vez no se pisan (cerrojo)" '( "$HOME/.local/bin/irokai" fondo siguiente & "$HOME/.local/bin/irokai" modo juego & wait ); "$HOME/.local/bin/irokai" modo normal; [ "$(cat "$HOME/.local/state/irokai/modo")" = normal ]'
prueba "diez Super+N seguidos sin colgarse" 'for i in $(seq 10); do "$HOME/.local/bin/irokai" fondo siguiente; done'
sleep 3; prueba "tras la ráfaga: configuración sin errores y estética aplicada" 'sin_errores && [ -s "$HOME/.local/state/irokai/estilo" ]'

seccion "Carga en reposo (dibujo por software: solo como referencia)"
cpu() { awk '{print $14+$15}' "/proc/$1/stat"; }
H=$(pgrep -x Hyprland | head -1); N=$(pgrep -f "^qs -c irokai" | head -1)
if [ -n "$H" ] && [ -n "$N" ]; then
    h0=$(cpu "$H"); n0=$(cpu "$N"); sleep 10; h1=$(cpu "$H"); n1=$(cpu "$N"); hz=$(getconf CLK_TCK)
    echo "  · Hyprland $(( (h1 - h0) * 100 / hz / 10 )) % de un núcleo · Irokai Shell $(( (n1 - n0) * 100 / hz / 10 )) % ($(awk '/VmRSS/{print int($2/1024)}' /proc/$N/status) MB) · RAM disponible $(free -m | awk '/Mem/{print $7}') MB" | tee "$SALIDA/carga.txt"
fi

prueba "ratón: editor de colores, bienvenida e inspector de widgets (dev/ci/raton.sh)" 'QT_QPA_PLATFORM_RATON=wayland bash "$REPO/dev/ci/raton.sh" > "$LOG/raton.log" 2>&1'

seccion "Desinstalar en marcha"
bash "$REPO/uninstall.sh" --si > "$LOG/desinstalar.log" 2>&1 && ok "uninstall.sh" || mal "uninstall.sh"
prueba "tras desinstalar: Hyprland sin errores, Irokai Shell parado y Noctalia en marcha" 'esperar "pgrep -x noctalia" 40; sin_errores && ! pgrep -f "^qs -c irokai" && pgrep -x noctalia'

for f in "$XDG_RUNTIME_DIR"/hypr/*/hyprland.log; do cp "$f" "$LOG/hyprland.log" 2>/dev/null; done
cp "${XDG_STATE_HOME:-$HOME/.local/state}/irokai/escritorio.log" "$LOG/escritorio.log" 2>/dev/null || echo "(sin escritorio.log)" > "$LOG/escritorio.log"   # el vigilante: caídas y reinicios
for d in "$XDG_RUNTIME_DIR"/quickshell/by-id/*/; do [ -f "$d/log.log" ] && cp "$d/log.log" "$LOG/qs-$(basename "$d").log"; done
echo
echo "Resultado: $n_ok correctas, $n_mal fallos"
for m in "${MALAS[@]}"; do echo "  ✘ $m"; done
[ "$n_mal" -eq 0 ] && echo "✔ Irokai funciona en vivo con estas versiones" || echo "✘ $n_mal fallo(s)"
exit $(( n_mal > 0 ))
