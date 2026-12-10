# shellcheck shell=bash
# 色界 Irokai CLI module: Sound effects (pw-play) and sound paths per look.
# Sourced by bin/irokai (in file-name order, which is the original order: some modules set variables at load time).
# Uses the globals set up in bin/irokai: IROKAI_HOME, SHARE, CFG, USERCFG, STATE, CACHE, CONF and the settings in irokai.conf.

# ─────────────────────────────────── sounds ───────────────────────────────────
ruta_sonido() { # ruta_sonido <event> → sound file from the theme (Ocean or freedesktop)
    local nombre
    case "$1" in
        inicio) nombre=desktop-login ;;        salir) nombre=desktop-logout ;;
        bloquear) nombre=service-logout ;;     desbloquear) nombre=service-login ;;
        volumen) nombre=audio-volume-change ;; estilo) nombre=completion-success ;;
        enchufar) nombre=power-plug ;;         desenchufar) nombre=power-unplug ;;
        bateria) nombre=battery-low ;;         conectar) nombre=device-added ;;
        desconectar) nombre=device-removed ;;  captura) nombre=completion-rotation ;;
        abrir) nombre=message-contact-in ;;    cerrar) nombre=message-contact-out ;;
        escritorio) nombre=button-pressed-modifier ;;
        error) nombre=dialog-error ;;          *) nombre="$1" ;;
    esac
    local d ext
    for d in /usr/share/sounds/ocean/stereo /usr/share/sounds/freedesktop/stereo; do
        for ext in oga ogg wav; do [ -f "$d/$nombre.$ext" ] && { echo "$d/$nombre.$ext"; return; }; done
    done
}
sonido() { # sonido <event>
    [ "$SONIDOS" = si ] && [ "$(cat "$STATE/modo" 2>/dev/null || echo normal)" = normal ] || return 0
    local f; f="$(ruta_sonido "$1")"
    [ -n "$f" ] && tiene pw-play && (pw-play --volume "${SONIDOS_VOLUMEN:-0.5}" "$f" >/dev/null 2>&1 &)
    return 0   # no sound file or no pw-play isn't an error
}
