#!/bin/bash
# Irokai Shell entero en un Hyprland dentro de una ventana (1600×900), con su propio bus de sesión.
# Uso: [AISLAR=1] dev/prueba-anidada.sh [segundos] [orden de prueba tras arrancar…]   (AISLAR=1: nada del HOME real)
#   Deja capturas en $SALIDA (por defecto /tmp/irokai-anidado) y el registro del shell.
# Para hablar con el shell de dentro: WAYLAND_DISPLAY/HYPRLAND_INSTANCE_SIGNATURE los escribe en $SALIDA/entorno.
cd "$(dirname "$0")/.." || exit 1
R="$PWD"; SEG="${1:-20}"; shift
# AISLAR=1: un HOME de usar y tirar (copia de ~/.config/irokai y ~/.local/state/irokai) y sin XDG_*_HOME, que en la sesión
# de la sesión apuntan a sus carpetas reales: sin esto el shell de dentro escribía en su estado (auditoría de robustez)
if [ "${AISLAR:-}" = 1 ]; then
    H="$(mktemp -d /tmp/irokai-aislado.XXXXXX)"; mkdir -p "$H/.config" "$H/.local/state" "$H/.cache" "$H/.local/share"
    cp -r "$HOME/.config/irokai" "$H/.config/" 2>/dev/null; cp -r "$HOME/.local/state/irokai" "$H/.local/state/" 2>/dev/null
    rm -f "$H/.local/state/irokai/.desenfoque-pausado"
    for d in fonts icons themes; do [ -e "$HOME/.local/share/$d" ] && ln -s "$HOME/.local/share/$d" "$H/.local/share/$d"; done
    [ -e "$HOME/.config/fontconfig" ] && ln -s "$HOME/.config/fontconfig" "$H/.config/fontconfig"
    cp -rL "$HOME/.config/hypr" "$H/.config/" 2>/dev/null   # (a copy: without hyprland.lua the shell thought it was the old config and sent old-style orders)
    unset XDG_CONFIG_HOME XDG_STATE_HOME XDG_CACHE_HOME XDG_DATA_HOME; export HOME="$H"
    echo "✔ aislado en $H"
fi
SALIDA="${SALIDA:-/tmp/irokai-anidado}"; mkdir -p "$SALIDA"; rm -f "$SALIDA"/*.png "$SALIDA/entorno"   # (el «entorno» de la vez anterior hacía hablar con un Hyprland que ya no existe)
export IROKAI_PRUEBA_ARRANQUE="sh -c 'export IROKAI_QS=$R/shell; env | grep -E \"^(WAYLAND_DISPLAY|HYPRLAND_INSTANCE_SIGNATURE|DBUS_SESSION_BUS_ADDRESS)=\" > $SALIDA/entorno; IROKAI_HOME=$R QSG_RENDER_LOOP=basic qs -p $R/shell > $SALIDA/shell.log 2>&1'"
timeout "$SEG" dbus-run-session -- Hyprland -c "$R/dev/anidado/hyprland.lua" >"$SALIDA/hyprland.log" 2>&1 &
pid=$!
for _ in $(seq 40); do [ -s "$SALIDA/entorno" ] && break; sleep 0.25; done
[ -s "$SALIDA/entorno" ] || { echo "✘ el Hyprland anidado no arrancó"; tail -5 "$SALIDA/hyprland.log"; exit 1; }
echo "✔ Hyprland anidado en marcha"; cat "$SALIDA/entorno"
# con una orden: al acabar se cierra el Hyprland de dentro (antes se quedaba abierto hasta agotar los segundos)
if [ $# -gt 0 ]; then sleep 3; ( set -a; . "$SALIDA/entorno"; set +a; "$@" ); kill $pid 2>/dev/null; fi
wait $pid 2>/dev/null
# la marca de «bloqueada» del escritorio de dentro (si se cerró bloqueado) no se deja suelta
( . "$SALIDA/entorno"; rm -f "${XDG_RUNTIME_DIR:-/tmp}/irokai-bloqueada-$HYPRLAND_INSTANCE_SIGNATURE" "${XDG_RUNTIME_DIR:-/tmp}/irokai-${HYPRLAND_INSTANCE_SIGNATURE: -24}-"* )
echo "--- errores del shell:"; grep -E "ERROR|WARN" "$SALIDA/shell.log" | grep -v textinput | head -20
