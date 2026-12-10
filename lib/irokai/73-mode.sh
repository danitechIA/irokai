# shellcheck shell=bash
# 色界 Irokai CLI module: The "irokai modo" command (normal / game / power saving).
# Sourced by bin/irokai (in file-name order, which is the original order: some modules set variables at load time).
# Uses the globals set up in bin/irokai: IROKAI_HOME, SHARE, CFG, USERCFG, STATE, CACHE, CONF and the settings in irokai.conf.

modo_al_iniciar() { # GameMode's game mode doesn't survive the session (no game is still running); one set by hand does, with a notice
    local m; m="$(cat "$STATE/modo" 2>/dev/null || echo normal)"
    if [ -f "$STATE/.modo-auto" ]; then AVISOS=no cmd_modo normal
    elif [ "$m" != normal ]; then aviso "Sigues en modo $m" "Super+$([ "$m" = juego ] && echo G || echo B) para quitarlo"; fi
}
cmd_modo() { # modo juego|ahorro|normal|alternar-juego|alternar-ahorro|juego-auto on|off
    local actual m; actual="$(cat "$STATE/modo" 2>/dev/null || echo normal)"; m="${1:-}"
    # juego-auto: GameMode (gamemoderun) calls this when a game opens and closes. Closing only goes back to "normal"
    # if game mode was set by GameMode, so a Super+G pressed earlier by hand is left alone.
    if [ "$m" = juego-auto ]; then
        case "${2:-}" in
            on)  [ "$actual" = juego ] && return 0; touch "$STATE/.modo-auto"; m=juego ;;
            off) [ -f "$STATE/.modo-auto" ] || return 0; m=normal ;;
            *)   die "uso: irokai modo juego-auto on|off" ;;
        esac
    fi
    [ "${2:-}" = on ] || rm -f "$STATE/.modo-auto"                       # any manual change makes it manual
    case "$m" in alternar-juego) [ "$actual" = juego ] && m=normal || m=juego ;; alternar-ahorro) [ "$actual" = ahorro ] && m=normal || m=ahorro ;; esac
    case "$m" in
        juego|ahorro)
            echo "$m" > "$STATE/modo"
            pkill -STOP -x mpvpaper 2>/dev/null                               # freeze the animated wallpaper (no GPU use)
            dnd_set si               # no notifications
            [ "$m" = ahorro ] && perfil_energia power-saver
            [ "$m" = juego ] && ! hay_nvidia && perfil_energia performance    # with NVIDIA, the change itself stutters the desktop
            { [ "$m" = juego ] || [ "$GRAFICA_SIEMPRE" = si ]; } && grafica_dedicada si || grafica_dedicada no   # game: everything you open uses the NVIDIA card
            escribir_ajustes_hypr; aplicar_rendimiento; modo_vivo
            aviso "Modo $m" "$([ "$m" = juego ] && echo "Máximo rendimiento · sin efectos · apps nuevas en la NVIDIA" || echo "Menos efectos y CPU: más batería")" "$([ "$m" = juego ] && echo device-gamepad-2 || echo battery-eco)" ;;
        normal)
            echo normal > "$STATE/modo"
            # the frozen video resumes; if an animated wallpaper was picked during the mode, it starts now
            # (and freezes again right away if windows cover it, instead of playing behind them until the next window change)
            if pgrep -x mpvpaper >/dev/null; then pkill -CONT -x mpvpaper 2>/dev/null; hyprctl eval 'IROKAI_REVISAR_WIDGETS()' >/dev/null 2>&1
            elif [ -f "$STATE/animado" ]; then AVISOS=no cmd_animado restaurar; fi
            dnd_set no
            # a single power profile change, so only one toast shows up
            [ "$ENERGIA_AUTO" = si ] && energia_auto || perfil_energia balanced
            [ "$GRAFICA_SIEMPRE" = si ] && grafica_dedicada si || grafica_dedicada no
            escribir_ajustes_hypr; aplicar_rendimiento; modo_vivo
            hyprctl eval 'IROKAI_REVISAR_WIDGETS()' >/dev/null 2>&1   # with windows on top, the animated wallpaper stays frozen
            aviso "Modo normal" "Todos los efectos activados" sparkles ;;
        *) echo "Modo actual: $actual  ·  uso: irokai modo [juego|ahorro|normal]" ;;
    esac
}

gamemode_ini() { # GameMode (gamemode package) turns game mode on when a game starts with "gamemoderun %command%"
    local f="$CFG/gamemode.ini"
    tiene gamemoded || return 0
    [ -f "$f" ] && return 0                                              # the user already has one: leave it alone
    printf '; Irokai: modo juego automático al abrir un juego (en Steam: Propiedades → Opciones de lanzamiento: gamemoderun %%command%%)\n[custom]\nstart=%s modo juego-auto on\nend=%s modo juego-auto off\n' \
        "$HOME/.local/bin/irokai" "$HOME/.local/bin/irokai" > "$f"
}
