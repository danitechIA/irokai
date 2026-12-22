# shellcheck shell=bash
# 色界 Irokai CLI module: Main menu, quick app, shortcuts, community and guide.
# Sourced by bin/irokai (in file-name order, which is the original order: some modules set variables at load time).
# Uses the globals set up in bin/irokai: IROKAI_HOME, SHARE, CFG, USERCFG, STATE, CACHE, CONF and the settings in irokai.conf.

# ─────────────────────────────────── main menu ───────────────────────────────────
cmd_menu() {
    local o
    o=$(cat <<EOF | menu "色界 Irokai"
Estética              cambia todo el look de golpe
Fondo                 elegir entre todos los fondos
Fondo aleatorio       de cualquier categoría
Siguiente fondo       de la misma categoría
Fondo animado         elegir un vídeo
Quitar fondo animado
Pantallas             externa, portátil, ambas, espejo, posición
Animaciones           suave, rápida, rebote, dramática…
Sonidos on/off
Probar sonidos
Ajustes                 colores, sonidos, modos, widgets…
Mover widgets           arrastra el reproductor y el visualizador
Añadir mis fondos       su estética se crea sola
Claro / oscuro
Copiar el look a la pantalla de inicio de sesión
Aplicar tema de Spotify
Atajos de teclado
Guía
Actualizar el sistema
Limpiar el sistema
Estado
EOF
)
    case "$o" in
        *Estética*) cmd_estilo ;;
        *"Fondo aleatorio"*) cmd_fondo aleatorio ;;
        *"Siguiente fondo"*) cmd_fondo siguiente ;;
        *"Fondo animado"*) cmd_animado elegir ;;
        *"Quitar fondo"*) cmd_animado parar ;;
        *Fondo*) cmd_fondo ;;
        *Pantallas*) "$IROKAI_HOME/bin/pantallas" menu ;;
        *Animaciones*) cmd_animaciones ;;
        *"Sonidos on"*) cmd_sonidos ;;
        *"Probar sonidos"*) cmd_sonidos probar ;;
        *Ajustes*) cmd_ajustes ;;
        *"Mover widgets"*) widgets_edit ;;
        *"Añadir mis fondos"*) mkdir -p "$WALLS/mios"; xdg-open "$WALLS/mios" >/dev/null 2>&1 &
            aviso "Añadir fondos" "Copia tus imágenes en la carpeta «mios» y ponlas con Super+N o «fondo mios»: su estética se crea sola." ;;
        *Claro*) cmd_tema alternar ;;
        *"pantalla de inicio"*) sincronizar_inicio_sesion && aviso "Inicio de sesión" "Ahora tiene tu fondo y tus colores" ;;
        *Spotify*) spotify_aplicar_pendiente; di "" "Hecho (si Spotify estaba abierto, se reiniciará al aplicar)";;
        *Atajos*) cmd_atajos ;;
        *Guía*) cmd_guia ;;
        *Actualizar*) cmd_actualizar ;;
        *Limpiar*) cmd_limpiar ;;
        *Estado*) cmd_estado; read -rp "$(L "Pulsa Enter para cerrar")" _ ;;
    esac
}

ruta_desktop() { # ruta_desktop <id>: an app's .desktop file (same folders and order as share/fichas.py)
    local d datos
    IFS=: read -ra datos <<<"${XDG_DATA_HOME:-$HOME/.local/share}:${XDG_DATA_DIRS:-/usr/local/share:/usr/share}:$HOME/.local/share/flatpak/exports/share:/var/lib/flatpak/exports/share"
    for d in "${datos[@]}"; do
        [ -n "$d" ] && [ -f "$d/applications/$1.desktop" ] && { echo "$d/applications/$1.desktop"; return 0; }
    done
    return 1
}
cmd_app_rapida() { # app-rapida [lista]: opens the app chosen for Super+W; if none or it was uninstalled, the default browser
    if [ "${1:-}" = lista ]; then
        printf '{"actual":"%s","apps":' "${APP_RAPIDA:-auto}"; python3 "$SHARE/apps.py"; printf '}\n'; return
    fi
    local id ruta="" pred
    pred=$(xdg-mime query default x-scheme-handler/https 2>/dev/null)
    for id in "${APP_RAPIDA:-auto}" "${pred%.desktop}" firefox google-chrome chromium brave-browser zen; do
        [ "$id" != auto ] && [ -n "$id" ] && ruta=$(ruta_desktop "$id") && break
    done
    if [ -z "$ruta" ]; then
        aviso "No encuentro ningún navegador: elige una app en Ajustes"
        shell_panel_open centro ajustes >/dev/null; return 1
    fi
    if tiene uwsm; then exec uwsm app -- "$id.desktop"; else exec gio launch "$ruta"; fi
}
ATAJOS_USUARIO="$CFG/hypr/config/irokai-atajos-usuario.lua"
cmd_atajos() { # atajos [cambiar <key> <new> | quitar <key> | restablecer <key>|todo]: no args lists them with a search box
    case "${1:-}" in
        cambiar|quitar|restablecer|generar)
            python3 "$SHARE/atajos_usuario.py" "$IROKAI_HOME/config/hypr/irokai-atajos.lua" "$CFG/hypr/config/binds.lua" \
                "$USERCFG/atajos.json" "$ATAJOS_USUARIO" "$@" || exit 1
            hyprctl reload >/dev/null 2>&1; [ "$1" = generar ] || hecho "Atajos al día" ;;
        "") python3 "$SHARE/atajos.py" "$CFG/hypr/config/binds.lua" "$CFG/hypr/config/irokai-atajos.lua" "$ATAJOS_USUARIO" | elegir "Atajos (escribe para buscar)" >/dev/null ;;
        *) die "Uso: irokai atajos [cambiar <tecla> <nueva> | quitar <tecla> | restablecer <tecla>|todo]  (teclas como Super+Alt+K)" ;;
    esac
}
cmd_reglas() { # reglas [listar | anadir <class> | poner <class> abrir|escritorio|opacidad <value> | quitar <class>]: how each app opens (Hyprland, sway, niri)
    [ $# -eq 0 ] && { shell_panel_open centro arranque >/dev/null; return; }
    python3 "$SHARE/reglas_ventanas.py" "$USERCFG/ventanas.json" "$CFG/hypr/config/irokai-ventanas-usuario.lua" "$@" || exit 1
    [ "$1" != listar ] || return 0
    local c e; for c in sway niri; do                               # the same rules, wherever Irokai is set up
        e=conf; [ $c = sway ] || e=kdl
        [ -f "$CFG/$c/irokai.$e" ] || continue
        # (prepared by an older version: its file doesn't include this one yet)
        grep -q irokai-ventanas "$CFG/$c/irokai.$e" || python3 "$SHARE/compositores.py" preparar $c >/dev/null 2>&1
        python3 "$SHARE/reglas_ventanas.py" "$USERCFG/ventanas.json" "$CFG/$c/irokai-ventanas.$e" generar
    done
    [ -z "${SWAYSOCK:-}" ] || swaymsg reload >/dev/null 2>&1        # (niri notices by itself)
    case "$1" in generar) ;; *) hyprctl reload >/dev/null 2>&1; hecho "Se nota en las ventanas que abras a partir de ahora" ;; esac
}
cmd_comunidad() { # comunidad: opens the Irokai Discord invite (help, people's desktops, news)
    source "$SHARE/tienda.conf" 2>/dev/null
    [ -n "${DISCORD:-}" ] || die "No hay enlace a la comunidad en esta versión"
    di "  " "Comunidad de Irokai en Discord: $DISCORD"
    [ -n "${WAYLAND_DISPLAY:-}${DISPLAY:-}" ] && { xdg-open "$DISCORD" >/dev/null 2>&1 & disown; }
    return 0
}
cmd_guia() {
    local g="$IROKAI_HOME/docs/guia/index.html"; [ -f "$g" ] || g="$HOME/Documentos/Guia-CachyOS/index.html"
    xdg-open "$g" >/dev/null 2>&1 &
    disown; return 0
}
# ─────────────────────── diagnostics, support and updates ───────────────────────
