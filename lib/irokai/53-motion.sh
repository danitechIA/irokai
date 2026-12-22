# shellcheck shell=bash
# 色界 Irokai CLI module: Sound and animation settings commands.
# Sourced by bin/irokai (in file-name order, which is the original order: some modules set variables at load time).
# Uses the globals set up in bin/irokai: IROKAI_HOME, SHARE, CFG, USERCFG, STATE, CACHE, CONF and the settings in irokai.conf.

# ─────────────────────────────────── sounds / animations ───────────────────────────────────
cmd_sonidos() {
    case "${1:-}" in
        si|on)    conf_set SONIDOS si;  SONIDOS=si; sonido estilo; di "" "Sonidos activados" ;;
        no|off)   conf_set SONIDOS no;  di "" "Sonidos desactivados" ;;
        todo)     conf_set SONIDOS si; conf_set SONIDOS_NIVEL todo; di "" "Sonidos también al abrir/cerrar ventanas y cambiar de escritorio" ;;
        normal)   conf_set SONIDOS si; conf_set SONIDOS_NIVEL normal; di "" "Sonidos solo en eventos importantes" ;;
        volumen)  local vol="${2:-0.5}"; vol="${vol/,/.}"
                  [[ "$vol" =~ ^(0(\.[0-9]+)?|1(\.0+)?)$ ]] || die "El volumen va de 0 a 1 (por ejemplo: 0.5)"
                  conf_set SONIDOS_VOLUMEN "$vol"; di "" "Volumen de los sonidos: $vol" ;;
        probar)   for s in inicio volumen abrir cerrar estilo; do echo "  ♪ $s"; sonido "$s"; sleep 0.9; done; return ;;
        "")       if [ "$SONIDOS" = si ]; then cmd_sonidos no; else cmd_sonidos si; fi; return ;;
        estado)   di "" "Sonidos: $(L "${SONIDOS:-si}") · nivel: $(L "${SONIDOS_NIVEL:-normal}") · volumen: ${SONIDOS_VOLUMEN:-0.5}"; return ;;
        *)        die "Uso: irokai sonidos [si|no|todo|normal|volumen 0.4|probar|estado]" ;;
    esac
    source "$CONF"; escribir_ajustes_hypr; recargar_hypr
}
cmd_animaciones() {
    local lista="auto fluida suave rapida rebote dramatica minima"
    case "${1:-}" in
        "") local a; a=$(printf '%s\n' $lista | menu "Animaciones"); [ -n "$a" ] && cmd_animaciones "$a" ;;
        siguiente)
            local arr=($lista) i=0 k; for k in "${!arr[@]}"; do [ "${arr[$k]}" = "$ANIMACIONES" ] && i=$(( (k + 1) % ${#arr[@]} )); done
            cmd_animaciones "${arr[$i]}" ;;
        auto|fluida|suave|rapida|rebote|dramatica|minima)
            conf_set ANIMACIONES "$1"; ANIMACIONES="$1"; escribir_ajustes_hypr; recargar_hypr
            aviso "Animaciones" "$1" ;;
        estado) echo "Animaciones: ${ANIMACIONES:-auto}" ;;
        *) die "Uso: irokai animaciones [$lista|estado]" ;;
    esac
}
