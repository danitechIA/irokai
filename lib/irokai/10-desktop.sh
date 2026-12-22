# shellcheck shell=bash
# 色界 Irokai CLI module: Talking to the running desktop (Irokai Shell IPC), config file helpers and palettes.
# Sourced by bin/irokai (in file-name order, which is the original order: some modules set variables at load time).
# Uses the globals set up in bin/irokai: IROKAI_HOME, SHARE, CFG, USERCFG, STATE, CACHE, CONF and the settings in irokai.conf.

# ── Talking to the desktop (Irokai Shell, a Quickshell config) ──
# Every call to the running desktop goes through qs_ipc. The helpers below are the only "API" the rest of this script
# uses, so the IPC target names (panel, fondo, sesion…) live in one place.
# The shell runs as "qs -c irokai" (~/.config/quickshell/irokai → shell/) and has to be addressed the same way:
# with "-p <path>" Quickshell treats it as a different instance and the calls go nowhere. IROKAI_QS overrides it for tests.
QS_DIR="$IROKAI_HOME/shell"
# (its own locale: with a LANG that isn't generated, as on a fresh Arch, Qt prints a warning in front of the answer and no
# command that reads it understood it: "irokai escritorio poner" said the desktop didn't exist)
qs_ipc()     { if [ -n "${IROKAI_QS:-}" ]; then LC_ALL=C.UTF-8 qs -p "$IROKAI_QS" ipc call "$@" 2>/dev/null; else LC_ALL=C.UTF-8 qs -c irokai ipc call "$@" 2>/dev/null; fi; }
# Start something that has to outlive its caller (the desktop itself) in its own systemd scope. With plain setsid it
# stays in the launching terminal's cgroup, and if that terminal gets killed (systemd-oomd does this) it takes the
# whole desktop down with it.
aparte() { if command -v systemd-run >/dev/null 2>&1 && systemctl --user show-environment >/dev/null 2>&1; then
               ( systemd-run --user --scope --quiet --collect -- "$@" >/dev/null 2>&1 < /dev/null 9>&- & )
           else ( setsid "$@" >/dev/null 2>&1 < /dev/null 9>&- & ); fi; }
# Commands that talk to Hyprland: from a TTY, over SSH or with Hyprland down they used to die with a Python traceback
hypr_o_salir() { hyprctl version >/dev/null 2>&1 && [ -n "$(hyprctl monitors -j 2>/dev/null)" ] || die "Hyprland no responde: esta orden se usa dentro del escritorio de Irokai (no desde una TTY ni por SSH)"; }
# Fedora's ffmpeg comes without x264: VP9 there. (captured first: "ffmpeg | grep -q" fails at random with pipefail)
sin_x264() { local e; e="$(ffmpeg -hide_banner -encoders 2>/dev/null)"; [[ -n "$e" && "$e" != *libx264* ]]; }
# Is the compositor still there? (any of them: Hyprland answers hyprctl; the rest, at least their Wayland socket)
# Sessions where the panels can't be drawn (no layer-shell): say why instead of crashing three times in a row
quitar_piezas_ajenas() { # niri and openSUSE's sway start waybar and a notification daemon: two bars, and Irokai without notifications
    pgrep -x Hyprland >/dev/null && return 0
    pkill -u "$(id -u)" -x "swaync|mako|dunst" 2>/dev/null
    # They may start after Irokai (openSUSE's swaync did, and kept the notifications: Quickshell takes over as soon as it leaves).
    # Only at login: opened later by hand, they stay
    ( for x in 2 4; do sleep "$x"; pkill -u "$(id -u)" -x "waybar|swaync|mako|dunst"; done ) >/dev/null 2>&1 8>&- 9>&- &
    return 0
}
encender_sonido() { # without systemd's user session (Void, Alpine, Gentoo with OpenRC…) nobody starts PipeWire: a silent desktop, volume at "muted"
    { tiene pipewire && [ -n "${XDG_RUNTIME_DIR:-}" ]; } || return 0
    systemctl --user show-environment >/dev/null 2>&1 && return 0
    local yo p; yo="$(id -u)"
    pgrep -u "$yo" -x pipewire >/dev/null || { aparte pipewire; sleep 0.7; }     # before the desktop: it connects once, when it starts
    # (some setups make pipewire itself start these two)
    for p in wireplumber pipewire-pulse; do tiene "$p" && ! pgrep -u "$yo" -x "$p" >/dev/null && aparte "$p"; done
    return 0
}
escritorio_imposible() {
    [ -z "${HYPRLAND_INSTANCE_SIGNATURE:-}" ] || return 1
    if [ "${XDG_SESSION_TYPE:-}" = x11 ] && [ -z "${WAYLAND_DISPLAY:-}" ]; then
        t "esta sesión es X11 y Irokai necesita Wayland. Cierra sesión y elige Hyprland, niri, sway o labwc en la pantalla de inicio."
    elif [[ ":${XDG_CURRENT_DESKTOP:-}:" == *:GNOME:* ]]; then
        t "GNOME no deja que otros programas pongan barras ni paneles. Cierra sesión y elige Hyprland, niri, sway o labwc en la pantalla de inicio."
    else return 1; fi
}
compositor_vivo() { if [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then hyprctl version >/dev/null 2>&1
                    elif hyprctl version >/dev/null 2>&1; then return 0
                    else case "${WAYLAND_DISPLAY:-}" in "") return 1 ;; /*) [ -S "$WAYLAND_DISPLAY" ] ;; *) [ -S "${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/$WAYLAND_DISPLAY" ] ;; esac; fi; }
shell_vivo() { qs_ipc panel estado >/dev/null; }   # is the desktop running? (exit status)

# Panels: shell_panel_open|shell_panel_toggle <name> [argument]. Names: centro, fondos, lanzador, rueda, hoy, sistema.
# (IPC prints nothing on success, only an error text on failure.)
shell_panel_open()   { qs_ipc panel abrir "$1" "${2:-}" | sed '/^$/d'; }
shell_panel_toggle() { qs_ipc panel alternar "$1" "${2:-}" | sed '/^$/d'; }

# Session
shell_lock()   { qs_ipc sesion bloquear >/dev/null; }
shell_locked() { [ "$(qs_ipc sesion estado)" = bloqueada ]; }

# Wallpaper: wallpaper_get [monitor] prints the path; wallpaper_set <path> [monitor] (no monitor = every screen).
wallpaper_get() { qs_ipc fondo actual "${1:-}"; }
monitores_json() { # [{name,width,height,focused…}]: Hyprland's own answer or, in any other compositor, the desktop's
    local j; j="$(hyprctl monitors -j 2>/dev/null)"; [[ "$j" == \[*\{* ]] || j="$(qs_ipc pantalla lista)"
    [[ "$j" == \[* ]] && printf '%s\n' "$j" || echo '[]'; }
wallpaper_set() { qs_ipc fondo poner "$1" "${2:-}"; }

# Desktop widgets layer
widgets_edit() { qs_ipc widgets editar >/dev/null; }
widgets_show() { qs_ipc widgets mostrar >/dev/null; }
widgets_hide() { qs_ipc widgets ocultar >/dev/null; }

# Misc toggles
dnd_set()            { qs_ipc notificaciones noMolestar "$1" >/dev/null; }   # dnd_set si|no: do not disturb
night_light_toggle() { qs_ipc pantalla luzNocturna "" >/dev/null; }
# Screens on/off (Hyprland 0.53+ with Lua config uses hl.dsp.*; older ones the classic dispatcher)
dpms() { if [ -z "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then qs_ipc pantalla encendida "$1"; elif [ -f "$HOME/.config/hypr/hyprland.lua" ]; then hyprctl dispatch "hl.dsp.dpms({ action = \"$1\" })"; else hyprctl dispatch dpms "$1"; fi >/dev/null; }

# Material 3 palette from an image: palette_from_image <image> <scheme> --dark|--light <output.json>
palette_from_image() { python3 "$SHARE/paleta_m3.py" "$1" --scheme "$2" "$3" -o "$4" 2>/dev/null; }

# Colour scheme the desktop is showing. Kept apart from .colores, which is what the user CHOSE (a look or a theme):
# writing the internal IrokaiFija/IrokaiViva palettes into .colores left it stuck there after locking colours or
# changing intensity (wallpaper colours never came back and light mode stopped applying).
color_scheme_get() { cat "$STATE/.colores-shell" 2>/dev/null || cat "$STATE/.colores" 2>/dev/null || echo wallpaper; }
color_scheme_set() { echo "$*" > "$STATE/.colores-shell"; [[ "$*" == custom\ Irokai* ]] || echo "$*" > "$STATE/.colores"; colores_esquema "$*"; }
# Fixed classic themes (catppuccin, dracula…) and Irokai's own palettes (IrokaiViva/IrokaiFija) are copied to the palette the shell reads
colores_esquema() {
    local nombre="${1##* }" origen=""
    case "$1" in
        builtin*) origen="$SHARE/temas/${nombre,,}.json" ;;
        custom*)  origen="$CFG/irokai/paletas/$nombre.json"; [ -f "$origen" ] || origen="$CFG/noctalia/palettes/$nombre.json" ;;
        *) return 0 ;;
    esac
    [ -f "$origen" ] || return 0
    local lado=dark; [ -f "$STATE/.claro" ] && lado=light
    # Irokai's own palettes (locked or custom colours) are rebuilt from their source image in the current mode (light or dark)
    # with every Material key; IrokaiFija.json/IrokaiViva.json only carry the dark variant in Noctalia's format.
    if [[ "$nombre" == IrokaiFija || "$nombre" == IrokaiViva ]]; then
        local img; if [ "$nombre" = IrokaiFija ]; then img="$(colores_fijos)"; else img="$(imagen_actual)"; fi
        local esq tmp="$CACHE/.paleta-esquema.json"; esq="$(cat "$STATE/.esquema" 2>/dev/null)"; esq="${esq:-vibrant}"
        if [ -f "$img" ] && python3 "$SHARE/paleta_m3.py" "$img" --scheme "$esq" "--$lado" -o "$tmp" 2>/dev/null \
           && python3 "$SHARE/paleta_viva.py" "$tmp" "$tmp.noct" "$(colores_k)" --m3 "$tmp" --acento "${COLORES_ACENTO:-primary}" --propios "${COLORES_PROPIOS:-}" 2>/dev/null; then
            rm -f "$tmp.noct"; mv -f "$tmp" "$CACHE/paleta-rapida.json"; return 0
        fi
        rm -f "$tmp" "$tmp.noct"
    fi
    # Always written with Material keys, which is what the desktop reads. Irokai's palettes come in Noctalia's format
    # (mPrimary…) and classic themes only ship "dark"; copied as-is, the desktop found none of its colours and fell back
    # to the pink defaults when colours were locked or a theme was used in light mode.
    IROKAI_SHARE="$SHARE" python3 - "$origen" "$lado" "$CACHE/paleta-rapida.json" <<'PY' 2>/dev/null
import json, os, sys
sys.path.insert(0, os.environ.get("IROKAI_SHARE", ""))
from paleta_formato import normalizar
d = json.load(open(sys.argv[1]))
lado = sys.argv[2]
try:   # a palette with only one side gets the other made from its own colours (same hues, light or dark)
    from paleta_editor import ambos
    p = ambos(d)[lado]
except Exception:
    p = normalizar(d, "dark")
if p.get("primary") and p.get("surface"):
    t = sys.argv[3] + ".tmp"; json.dump(p, open(t, "w")); os.replace(t, sys.argv[3])
PY
}
# esperar_a SECONDS command…: re-run the command every 0.1 s until it succeeds (0) or time runs out (1).
# Better than a fixed sleep: a fast PC doesn't wait for nothing and a slow one doesn't move on too early.
esperar_a() { local i n=$(( $1 * 10 )); shift; for ((i = 0; i < n; i++)); do "$@" && return 0; sleep 0.1; done; return 1; }
jstr() { local t="${1//\\/\\\\}"; t="${t//\"/\\\"}"; printf '%s' "${t//$'\n'/ }"; }   # text → safe inside "…" in JSON
jstrv() { # jstrv VAR…: the same, in place. For loops: "$(jstr …)" starts a process per text and the Centre had hundreds
    local _v _t; for _v; do _t="${!_v//\\/\\\\}"; _t="${_t//\"/\\\"}"; printf -v "$_v" '%s' "${_t//$'\n'/ }"; done
}
conf_set() { # conf_set KEY value. irokai.conf is loaded with "source", so the value is quoted safely and the whole
    # line is replaced in one go. Unquoted values broke on spaces ("Mi estudio" ran as a command) and "&" or "|"
    # broke the sed. Simple → unquoted; with spaces → double quotes; $ ` " \ → rejected.
    local k="$1" v="$2" linea
    [[ "$k" =~ ^[A-Z_][A-Z0-9_]*$ ]] || { echo "conf_set: clave no válida: $k" >&2; return 1; }
    if [[ "$v" =~ ^[A-Za-z0-9._/:,+@%=-]*$ ]]; then linea="$k=$v"
    elif [[ "$v" != *[\$\`\"\\]* ]]; then linea="$k=\"$v\""
    else echo "conf_set: el valor no puede llevar \$, \`, comillas dobles ni \\" >&2; return 1; fi
    python3 - "$CONF" "$k" "$linea" <<'PY'
import os, sys, tempfile
p, k, linea = sys.argv[1:]
try: filas = open(p, encoding="utf-8").read().splitlines()
except FileNotFoundError: filas = []
hecho, salida = False, []
for f in filas:
    if f.startswith(k + "="):
        if not hecho: salida.append(linea); hecho = True
    else: salida.append(f)
if not hecho: salida.append(linea)
fd, t = tempfile.mkstemp(dir=os.path.dirname(p) or ".", prefix=".irokai-conf-")
with os.fdopen(fd, "w", encoding="utf-8") as o: o.write("\n".join(salida) + "\n")
if os.path.exists(p): os.chmod(t, os.stat(p).st_mode & 0o777)
os.replace(t, p)
PY
}
