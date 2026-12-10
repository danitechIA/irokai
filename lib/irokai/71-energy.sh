# shellcheck shell=bash
# 色界 Irokai CLI module: Power source, battery warnings and power profiles.
# Sourced by bin/irokai (in file-name order, which is the original order: some modules set variables at load time).
# Uses the globals set up in bin/irokai: IROKAI_HOME, SHARE, CFG, USERCFG, STATE, CACHE, CONF and the settings in irokai.conf.

enchufado() { local f; for f in /sys/class/power_supply/{AC,ACAD,ADP1,ADP0}*/online; do [ -f "$f" ] && { [ "$(cat "$f")" = 1 ]; return; }; done; return 0; }
bateria_leer() { # → "percent status" (Charging, Discharging, Full…) of the first battery, or nothing without one
    local b; for b in "${IROKAI_BATERIA:-/sys/class/power_supply}"/BAT*; do
        [ -r "$b/capacity" ] && { echo "$(cat "$b/capacity") $(cat "$b/status" 2>/dev/null || echo Unknown)"; return 0; }; done; return 1
}
aviso_bateria() { # aviso_bateria [enchufar|desenchufar]: low battery (20, 10, 5 %), fully charged and charger; each one once
    local pc est ult; read -r pc est < <(bateria_leer) || return 0
    ult="$(cat "$STATE/.bateria-aviso" 2>/dev/null)"
    case "${1:-}" in
        enchufar)    aviso "Cargando" "Batería al $pc %" plug; return 0 ;;
        desenchufar) aviso "Con batería" "Queda un $pc %" battery; rm -f "$STATE/.bateria-aviso"; return 0 ;;
    esac
    if [ "$est" = Discharging ]; then
        local u; for u in 5 10 20; do
            if [ "$pc" -le "$u" ]; then
                [ "$ult" = "$u" ] && return 0
                echo "$u" > "$STATE/.bateria-aviso"; sonido bateria
                aviso "Batería baja" "Queda un $pc %$([ "$u" -le 10 ] && echo " · enchufa el cargador")" battery-1; return 0
            fi
        done
    elif [ "$pc" -ge 100 ] || [ "$est" = Full ]; then
        [ "$ult" = lleno ] && return 0
        echo lleno > "$STATE/.bateria-aviso"; aviso "Batería cargada" "Al 100 %: ya puedes desenchufar" battery-4
    fi
}
perfil_energia() { # perfil_energia <perfil>: only if it changes. On laptops with an NVIDIA card every change of profile
    # wakes the card (the BIOS notifies its driver) and the desktop stutters for ~1 s, so it's never set twice
    [ "$(powerprofilesctl get 2>/dev/null)" = "$1" ] && return 0
    powerprofilesctl set "$1" 2>/dev/null
}
hay_nvidia() { grep -qx 0x10de /sys/bus/pci/devices/*/vendor 2>/dev/null; }   # sysfs only: lspci/nvidia-smi wake the card

cmd_energia() { # irokai energia [ahorro|equilibrado|rendimiento]: the power profile by hand
    local p
    case "${1:-}" in
        ahorro) p=power-saver ;; equilibrado) p=balanced ;; rendimiento) p=performance ;;
        ""|ver) powerprofilesctl get 2>/dev/null; return 0 ;;
        *) die "Uso: irokai energia ahorro|equilibrado|rendimiento" ;;
    esac
    perfil_energia "$p"
    hay_nvidia && aviso "Energía: $1" "Cada cambio de perfil despierta la gráfica NVIDIA (la BIOS avisa a su controlador) y el escritorio puede dar un tirón de un segundo. No queda encendida: se vuelve a dormir sola. Cámbialo solo cuando lo necesites." battery \
        || aviso "Energía: $1" "" battery
}

energia_auto() { # power profile from the charger state (normal mode only)
    [ "$ENERGIA_AUTO" = si ] || return 0
    [ "$(cat "$STATE/modo" 2>/dev/null || echo normal)" = normal ] || return 0
    local p; enchufado && p=balanced || p=power-saver
    perfil_energia "$p"
    aplicar_rendimiento
}

modo_vivo() { # applies the mode's settings, animations and effects without reloading Hyprland (reloads if that fails)
    tiene hyprctl || return 0
    local d="$HYPR_IROKAI"
    hyprctl eval "dofile('$d/ajustes.lua'); dofile('$d/curvas.lua'); dofile('$d/animaciones.lua')
        if IROKAI_APLICAR_MODO then IROKAI_APLICAR_MODO() end; dofile('$d/rendimiento.lua')" 2>/dev/null | grep -qx ok || recargar_hypr
}
