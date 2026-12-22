# shellcheck shell=bash
# 色界 Irokai CLI module: Power source, battery warnings and power profiles.
# Sourced by bin/irokai (in file-name order, which is the original order: some modules set variables at load time).
# Uses the globals set up in bin/irokai: IROKAI_HOME, SHARE, CFG, USERCFG, STATE, CACHE, CONF and the settings in irokai.conf.

enchufado() { # on mains? By the kind of supply, not its name (AC, ACAD, ADP1, AC0… and USB-C chargers); without a battery, always
    local d raiz="${IROKAI_BATERIA:-/sys/class/power_supply}" tipo hay="" bat=""
    for d in "$raiz"/*; do
        read -r tipo 2>/dev/null < "$d/type" || continue
        [ "$(cat "$d/scope" 2>/dev/null)" = Device ] && continue      # a mouse or a headset
        case "$tipo" in
            Battery) bat=1 ;;
            Mains|USB*) [ -f "$d/online" ] || continue; hay=1; [ "$(cat "$d/online" 2>/dev/null)" != 0 ] && return 0 ;;
        esac
    done
    [ -z "$bat" ] || [ -z "$hay" ]
}
bateria_leer() { # → "percent status" (Charging, Discharging, Full…) of the first battery, or nothing without one
    local b; for b in "${IROKAI_BATERIA:-/sys/class/power_supply}"/BAT*; do
        [ -r "$b/capacity" ] && { echo "$(cat "$b/capacity") $(cat "$b/status" 2>/dev/null || echo Unknown)"; return 0; }; done; return 1
}
aviso_bateria() { # aviso_bateria [enchufar|desenchufar]: fully charged notice and low battery sound (20, 10, 5 %), each one once; the shell shows the rest
    local pc est ult; read -r pc est < <(bateria_leer) || return 0
    ult="$(cat "$STATE/.bateria-aviso" 2>/dev/null)"
    case "${1:-}" in
        enchufar)    return 0 ;;                                   # (the floating indicator already says "Cargando · 54 %")
        desenchufar) rm -f "$STATE/.bateria-aviso"; return 0 ;;
    esac
    if [ "$est" = Discharging ]; then
        local u; for u in 5 10 20; do
            if [ "$pc" -le "$u" ]; then
                [ "$ult" = "$u" ] && return 0
                # only the sound: the desktop shows the notice, with the time left (both did, and you got two)
                echo "$u" > "$STATE/.bateria-aviso"; sonido bateria; return 0
            fi
        done
    elif [ "$pc" -ge 100 ] || [ "$est" = Full ]; then
        [ "$ult" = lleno ] && return 0
        echo lleno > "$STATE/.bateria-aviso"; aviso "Batería cargada" "Al 100 %: ya puedes desenchufar" battery-4
    fi
}
energia_puesta() { # the power profile in use. Asked over D-Bus: "powerprofilesctl" starts Python and spends 40 times more CPU just to say it
    local r; r="$(busctl get-property net.hadess.PowerProfiles /net/hadess/PowerProfiles net.hadess.PowerProfiles ActiveProfile 2>/dev/null)"
    if [[ "$r" == 's "'*'"' ]]; then r="${r#s \"}"; echo "${r%\"}"; else powerprofilesctl get 2>/dev/null; fi
}
perfil_energia() { # perfil_energia <perfil>: only if it changes. On laptops with an NVIDIA card every change of profile
    # wakes the card (the BIOS notifies its driver) and the desktop stutters for ~1 s, so it's never set twice
    [ "$(energia_puesta)" = "$1" ] && return 0
    powerprofilesctl set "$1" 2>/dev/null
}
hay_nvidia() { grep -qx 0x10de /sys/bus/pci/devices/*/vendor 2>/dev/null; }   # sysfs only: lspci/nvidia-smi wake the card

cmd_energia() { # irokai energia [ahorro|equilibrado|rendimiento]: the power profile by hand
    local p
    case "${1:-}" in
        ahorro) p=power-saver ;; equilibrado) p=balanced ;; rendimiento) p=performance ;;
        ""|ver) energia_puesta; return 0 ;;
        *) die "Uso: irokai energia ahorro|equilibrado|rendimiento" ;;
    esac
    tiene powerprofilesctl || die "Falta power-profiles-daemon: es lo que cambia el perfil de energía"
    perfil_energia "$p" || die "El equipo no deja poner ese perfil de energía"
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
