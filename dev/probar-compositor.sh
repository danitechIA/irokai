#!/bin/bash
# Irokai Shell dentro de otro compositor, SIN PANTALLA (no se ve nada en tu escritorio) y con una casa falsa.
#   dev/probar-compositor.sh sway|niri|labwc|wayfire|river|x11 <carpeta de salida> [guion.sh]
# COMP_RAIZ=<carpeta>: compositores sin instalar (paquetes extraídos ahí). El guion se ejecuta dentro cuando el shell está listo
# ($QS «ipc call …», $SAL, la función foto <nombre>); sin guion: una foto de la barra, el Centro y la vista general.
# COMP_LANG=en_GB.UTF-8: el idioma con el que arranca (por defecto, español).
# teclas Right Return "texto": teclado virtual.  # raton <x> <y> [clic|derecho|central|rueda N|pulsa|suelta]: un ratón virtual de verdad, solo dentro de la jaula.
# COMP_REAL=1: como en un equipo de verdad: la configuración que escribe «irokai compositor preparar», su arranque y sus atajos (sway, niri, labwc, wayfire).
# niri no sabe ir sin pantalla: corre dentro de un sway sin pantalla.
# Va en su propio espacio de procesos (bwrap) y sin el D-Bus del sistema: dentro no existen los procesos de tu sesión ni logind.
# (21/12/2026: un «kill $PPID» de aquí dio con «systemd --user» y cerró la sesión real.) Nada de matar por PPID.
set -u
# (in a disposable container, GitHub's, there is no session to protect and bwrap isn't allowed)
SUELTO=""; [ -n "${CI:-}" ] && { [ -e /.dockerenv ] || [ -e /run/.containerenv ]; } && SUELTO=1
[ -n "$SUELTO" ] || command -v bwrap >/dev/null || { echo "Hace falta bubblewrap: sin él la prueba podría tocar tu sesión"; exit 1; }
# Todo en solo lectura menos /tmp y la carpeta de salida (22/12/2026, al empezar a pulsar botones de verdad: ni el repositorio, ni
# tu carpeta, ni el brillo en /sys pueden cambiar). COMP_SIN_RED=1: además, sin internet.
JAULA=(bwrap --ro-bind / / --dev-bind /dev /dev --bind /tmp /tmp --unshare-pid --proc /proc --tmpfs /run/dbus --tmpfs /run/systemd --tmpfs "/run/user/$(id -u)" --die-with-parent --new-session)
[ -n "${COMP_SIN_RED:-}" ] && JAULA+=(--unshare-net)
# COMP_SIN_GPU=1: as on a machine with no graphics card (GitHub's): no /dev/dri, everything drawn by the processor
[ -n "${COMP_SIN_GPU:-}" ] && { JAULA+=(--tmpfs /dev/dri); export WLR_RENDERER=pixman; }
[ -n "$SUELTO" ] && JAULA=(env)
[ "$1" = jaula ] && { shift; exec "${JAULA[@]}" "$@"; }      # comprobar el aislamiento sin abrir ningún compositor
C="$1"; SAL="$(mkdir -p "$2" && cd "$2" && pwd)"; GUION="${3:-}"; [ -n "$GUION" ] && GUION="$(readlink -f "$GUION")"
REPO="$(cd "$(dirname "$0")/.." && pwd)"
[ -n "$SUELTO" ] || JAULA+=(--bind "$SAL" "$SAL")
R="$(mktemp -d)"; mkdir -p "$R/casa/.config/irokai" "$R/casa/.cache/irokai" "$R/run"; chmod 700 "$R/run"
trap 'rm -rf "$R"' EXIT
# órdenes que tocarían el equipo de verdad (monitores por i2c, apagar…): de mentira, y queda apuntado que se pidieron
mkdir -p "$R/falsas"; for x in ddcutil brightnessctl systemctl loginctl xdg-open pkexec sudo nmcli bluetoothctl hyprctl; do
    printf '#!/bin/sh\necho "%s $*" >> "%s/ordenes.txt"\n' "$x" "$SAL" > "$R/falsas/$x"; chmod +x "$R/falsas/$x"; done
P="$R/falsas:/usr/bin:/bin"; LIB=""; DATOS="/usr/local/share:/usr/share"
[ -n "${COMP_RAIZ:-}" ] && { P="$COMP_RAIZ/usr/bin:$P"; LIB="$COMP_RAIZ/usr/lib"; DATOS="$COMP_RAIZ/usr/share:$DATOS"; }
[ -n "${COMP_FONDO:-}" ] && { mkdir -p "$R/casa/Imágenes/Wallpapers"; while IFS= read -r f; do [ -f "$f" ] || continue; d="$R/casa/Imágenes/Wallpapers/${COMP_CARPETAS:+$(basename "$(dirname "$f")")/}"; mkdir -p "$d"; cp "$f" "$d"; done <<< "$COMP_FONDO"; }   # (varias: una por línea; COMP_CARPETAS=1 guarda la carpeta de cada una, que dice su estética)
# la letra e iconos que instala Irokai, como en un equipo de verdad
mkdir -p "$R/casa/.local/share"; ln -s "$REPO/share/fuentes" "$R/casa/.local/share/fonts"
[ -n "${COMP_AJUSTES:-}" ] && cp "$COMP_AJUSTES" "$R/casa/.config/irokai/shell.json"
# COMP_DATOS=<folder>: copied over the made-up home before starting (sample usage, weather…)
[ -n "${COMP_DATOS:-}" ] && cp -r "$COMP_DATOS/." "$R/casa/"
cat > "$R/dentro.sh" <<'D'
#!/bin/bash
export XDG_CURRENT_DESKTOP="$COMP"
QS="qs -p $REPO/shell"; export QS
foto() { if [ "$COMP" = x11 ]; then import -window root "$SAL/$COMP-$1.png"; else grim "$SAL/$COMP-$1.png"; fi 2>>"$SAL/$COMP.log"; }
if [ -n "$COMP_REAL" ]; then QS="qs -c irokai"; s=""        # Irokai starts by itself, from the compositor's own config
else $QS --no-duplicate > "$SAL/$COMP.log" 2>&1 & s=$!; fi
for _ in $(seq 60); do $QS ipc call panel estado >/dev/null 2>&1 && break; sleep 0.25; done
[ -n "${APPS:-}" ] && { eval "$APPS"; }
# raton 100 200 clic · raton 100 200 rueda 2 · raton 10 10 pulsa; raton 300 10 suelta   (dev/raton-jaula.py)
mkfifo "$HOME/raton"; case "$COMP" in labwc|wayfire) TAM=1280x720 ;; *) TAM=1920x1080 ;; esac      # (the coordinates are those of a one-display desktop)
COMP_TAM="${COMP_TAM:-$TAM}" python3 "$REPO/dev/raton-jaula.py" < "$HOME/raton" 2>>"$SAL/$COMP.log" & exec 9> "$HOME/raton"
raton() { echo "$1 $2" >&9; shift 2; [ $# -gt 0 ] && { sleep 0.15; echo "$*" >&9; }; sleep 0.25; }
# teclas Right Down Return   ·   teclas "texto a escribir"   ·   teclas ctrl+z   (each wtype plugs in a new keyboard and its first key gets lost: a mute one goes first)
teclas() { local a=(-s 250 -k Shift_L -s 120) t; for t in "$@"; do case "$t" in ctrl+shift+Tab) a+=(-M ctrl -M shift -k Tab -m shift -m ctrl -s 120) ;; ctrl+[A-Z]?*) a+=(-M ctrl -k "${t#ctrl+}" -m ctrl -s 120) ;; shift+[A-Z]?*) a+=(-M shift -k "${t#shift+}" -m shift -s 120) ;; ctrl+?) a+=(-M ctrl -k "${t#ctrl+}" -m ctrl -s 120) ;; *" "*) a+=(-d 30 "$t" -s 120) ;; [A-Z]?*) a+=(-k "$t" -s 120) ;; *) a+=(-d 30 "$t" -s 120) ;; esac; done; wtype "${a[@]}"; sleep 0.25; }
# atajo super+space   ·   atajo ctrl+shift+Escape: with the codes of a real keyboard (dev/teclado-jaula.py; Wayfire ignores wtype's)
# (niri hands a virtual keyboard's keys straight to the window: they go to the sway it runs in, as a real keyboard's would)
atajo() { WAYLAND_DISPLAY="${FUERA:-$WAYLAND_DISPLAY}" python3 "$REPO/dev/teclado-jaula.py" "$@" 2>>"$SAL/$COMP.log"; }
sleep 2
if [ -n "$GUION" ]; then . "$GUION"
else foto barra; $QS ipc call panel abrir centro inicio; sleep 1.5; foto centro; $QS ipc call panel abrir vista ''; sleep 1.5; foto vista; $QS ipc call panel cerrar; fi
[ -n "$s" ] && { kill "$s" 2>/dev/null; wait "$s" 2>/dev/null; } || cp "$XDG_RUNTIME_DIR"/quickshell/by-id/*/log.log "$SAL/$COMP.log" 2>/dev/null
echo fin > "$SAL/$COMP.fin"
D
chmod +x "$R/dentro.sh"; rm -f "$SAL/$C.fin"
if [ -n "${COMP_REAL:-}" ]; then
    K="$R/casa/.config"; mkdir -p "$R/casa/.local/bin" "$K/quickshell"; ln -s "$REPO/bin/irokai" "$R/casa/.local/bin/irokai"; ln -s "$REPO/shell" "$K/quickshell/irokai"
    serie=""; for f in sway:etc/sway/config niri:usr/share/doc/niri/default-config.kdl wayfire:usr/share/doc/wayfire/wayfire.ini; do
        [ "${f%%:*}" = "$C" ] && for r in "${COMP_RAIZ:-/}" /; do [ -f "$r/${f#*:}" ] && { serie="$r/${f#*:}"; break; }; done; done
    HOME="$R/casa" XDG_CONFIG_HOME="$K" IROKAI_DE_SERIE="$serie" WAYFIRE_PLUGIN_XML_PATH="${COMP_RAIZ:+$COMP_RAIZ/usr/share/wayfire/metadata}" python3 "$REPO/share/compositores.py" preparar "$C" || exit 1
fi
cat > "$R/sway.conf" <<S
output * resolution 1920x1080
default_border none
S
case "$C" in
    sway)     echo "exec sh -c '$R/dentro.sh; swaymsg exit'" >> "$R/sway.conf"; ORDEN=(sway -c "$R/sway.conf") ;;
    niri)     printf 'hotkey-overlay { skip-at-startup; }\nprefer-no-csd\nspawn-at-startup "sh" "-c" "%s/dentro.sh; niri msg action quit -s"\n' "$R" > "$R/niri.kdl"
              echo "exec sh -c 'FUERA=\$WAYLAND_DISPLAY niri -c $R/niri.kdl; swaymsg exit'" >> "$R/sway.conf"; ORDEN=(sway -c "$R/sway.conf") ;;
    labwc)    mkdir -p "$R/labwc"; printf '<labwc_config><desktops number="4"/></labwc_config>' > "$R/labwc/rc.xml"; ORDEN=(labwc -C "$R/labwc" -S "$R/dentro.sh") ;;
    wayfire)  printf '[core]\nplugins = autostart foreign-toplevel ext-toplevel wayfire-shell alpha place decoration vswitch wm-actions ipc ipc-rules xdg-activation session-lock\n[autostart]\nautostart_wf_shell = false\na = sh -c "%s/dentro.sh"\n' "$R" > "$R/wayfire.ini"; ORDEN=(wayfire -c "$R/wayfire.ini")
              if [ -n "$LIB" ]; then ORDEN+=(-B "$LIB/wayfire/libdefault-config-backend.so"); export WAYFIRE_PLUGIN_PATH="$LIB/wayfire" WAYFIRE_PLUGIN_XML_PATH="$COMP_RAIZ/usr/share/wayfire/metadata"; fi ;;
    x11)      # openbox on a rootful Xwayland window, inside a sway without a display
              printf '#!/bin/sh\nexport DISPLAY=:77 XDG_SESSION_TYPE=x11 QT_QPA_PLATFORM=xcb\nXwayland :77 -geometry 1920x1080 -noreset & x=$!\nsleep 1.5; unset WAYLAND_DISPLAY SWAYSOCK\nopenbox & sleep 0.5\n%s/dentro.sh; kill $x; swaymsg -s "$S0" exit\n' "$R" > "$R/x11.sh"; chmod +x "$R/x11.sh"
              echo "exec sh -c 'S0=\$SWAYSOCK $R/x11.sh'" >> "$R/sway.conf"; ORDEN=(sway -c "$R/sway.conf") ;;
    river)    printf '#!/bin/sh\n%s/dentro.sh\n' "$R" > "$R/river-init"; chmod +x "$R/river-init"; ORDEN=(river -c "$R/river-init") ;;
    *) echo "no conozco «$C»"; exit 1 ;;
esac
[ -n "${COMP_REAL:-}" ] && case "$C" in
    sway)    printf 'output * resolution 1920x1080\nexec sh -c "%s/dentro.sh; swaymsg exit"\n' "$R" >> "$K/sway/config"; ORDEN=(sway -c "$K/sway/config") ;;
    niri)    printf 'spawn-at-startup "sh" "-c" "%s/dentro.sh; niri msg action quit -s"\n' "$R" >> "$K/niri/config.kdl"; printf 'input { mod-key-nested "Super"; }\n' > "$K/niri/prueba.kdl"; echo 'include "prueba.kdl"' >> "$K/niri/config.kdl"; sed -i 's#^\( *\)// skip-at-startup#\1skip-at-startup#' "$K/niri/config.kdl"; sed -i "s#$R/niri.kdl#$K/niri/config.kdl#" "$R/sway.conf" ;;
    labwc)   ORDEN=(labwc -C "$K/labwc" -S "$R/dentro.sh") ;;
    wayfire) sed -i "s#^\[autostart\]#&\nprueba = sh -c \"$R/dentro.sh\"#" "$K/wayfire.ini"; for i in "${!ORDEN[@]}"; do [ "${ORDEN[i]}" = "$R/wayfire.ini" ] && ORDEN[i]="$K/wayfire.ini"; done ;;
esac
# COMP_APPS_FALSAS=1: el lanzador ve doce apps de mentira que solo apuntan que se abrieron (pulsándolo todo abría las de verdad)
[ -n "${COMP_APPS_FALSAS:-}" ] && { DATOS="$R/datos"; mkdir -p "$DATOS/applications"; ln -s /usr/share/icons /usr/share/mime "$DATOS/"
    for i in $(seq 12); do printf '[Desktop Entry]\nType=Application\nName=Prueba %s\nIcon=kitty\nExec=%s/falsas/abrir-app %s\nCategories=Utility;\n' "$i" "$R" "$i" > "$DATOS/applications/prueba$i.desktop"; done
    # =bonitas: the same, with names and icons of everyday apps (photos and videos for the website: never the real ones of whoever takes them)
    [ "$COMP_APPS_FALSAS" = bonitas ] && { rm "$DATOS/applications"/prueba*.desktop; while IFS='|' read -r i n c k; do
        [ -f "/usr/share/icons/Papirus/64x64/apps/$c.svg" ] && c="/usr/share/icons/Papirus/64x64/apps/$c.svg"
        printf '[Desktop Entry]\nType=Application\nName=%s\nIcon=%s\nExec=%s/falsas/abrir-app %s\nCategories=%s;\n' "$n" "$c" "$R" "$i" "$k" > "$DATOS/applications/$i.desktop"; done <<'A'
kitty|Terminal|kitty|System
firefox|Firefox|firefox|Network
org.gnome.Nautilus|Archivos|system-file-manager|System
code|Editor|accessories-text-editor|Development
musica|Música|multimedia-audio-player|AudioVideo
fotos|Fotos|image-viewer|Graphics
dibujo|Dibujo|applications-graphics|Graphics
correo|Correo|internet-mail|Network
calendario|Calendario|office-calendar|Office
calculadora|Calculadora|accessories-calculator|Utility
juegos|Juegos|applications-games|Game
ajustes|Ajustes|preferences-system|Settings
A
    }
    printf '#!/bin/sh\necho "app $*" >> "%s/ordenes.txt"\n' "$SAL" > "$R/falsas/abrir-app"; chmod +x "$R/falsas/abrir-app"; }
env -i HOME="$R/casa" USER="${COMP_USER:-prueba}" LANG="${COMP_LANG:-es_ES.UTF-8}" PATH="$P" LD_LIBRARY_PATH="$LIB" XDG_RUNTIME_DIR="$R/run" XDG_DATA_DIRS="$DATOS" \
    WLR_BACKENDS=headless WLR_HEADLESS_OUTPUTS="${COMP_PANTALLAS:-1}" WLR_LIBINPUT_NO_DEVICES=1 WLR_RENDERER="${WLR_RENDERER:-gles2}" $([ -n "${COMP_SIN_GPU:-}" ] && echo "LIBGL_ALWAYS_SOFTWARE=1 WLR_RENDERER_ALLOW_SOFTWARE=1" || echo WLR_RENDER_DRM_DEVICE=/dev/dri/renderD128) LIBSEAT_BACKEND=noop \
    $([ -z "${COMP_REAL:-}" ] && echo "IROKAI_DEV=1") COMP_REAL="${COMP_REAL:-}" IROKAI_QS="$REPO/shell" IROKAI_INTERNA="${IROKAI_INTERNA:-}" IROKAI_PRUEBAS=1 IROKAI_HOME="$REPO" IROKAI_BIN="$REPO/bin/irokai" QSG_RENDER_LOOP=threaded MALLOC_CONF="${COMP_MALLOC-narenas:4}" \
    WAYFIRE_PLUGIN_PATH="${WAYFIRE_PLUGIN_PATH:-}" WAYFIRE_PLUGIN_XML_PATH="${WAYFIRE_PLUGIN_XML_PATH:-}" \
    REPO="$REPO" SAL="$SAL" COMP="$C" GUION="$GUION" APPS="${APPS:-}" \
    timeout "${COMP_MAX:-45}" "${JAULA[@]}" bash -c 'fin="$1"; shift; dbus-run-session -- "$@" & c=$!
        while kill -0 $c 2>/dev/null && [ ! -f "$fin" ]; do sleep 0.3; done; sleep 0.5' _ "$SAL/$C.fin" "${ORDEN[@]}" > "$SAL/$C-compositor.log" 2>&1   # (al salir, la jaula se lleva todo lo de dentro)
grep -q "Failed to load configuration" "$SAL/$C.log" 2>/dev/null && { echo "✘ el shell no carga:"; grep "caused by" "$SAL/$C.log"; exit 1; }      # (22/12/2026: decía ✔ con fotos en negro)
[ -f "$SAL/$C.fin" ] && echo "✔ $C: $(ls "$SAL" | grep -c "^$C-.*png") fotos en $SAL" || { echo "✘ $C no terminó"; tail -5 "$SAL/$C-compositor.log"; exit 1; }
