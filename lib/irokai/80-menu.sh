# shellcheck shell=bash
# 色界 Irokai CLI module: Main menu, quick app, shortcuts, community and guide.
# Sourced by bin/irokai (in file-name order, which is the original order: some modules set variables at load time).
# Uses the globals set up in bin/irokai: IROKAI_HOME, SHARE, CFG, USERCFG, STATE, CACHE, CONF and the settings in irokai.conf.

# ─────────────────────────────────── main menu ───────────────────────────────────
cmd_menu() {
    local o
    o=$(cat <<EOF | elegir "色界 Irokai"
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
        *Spotify*) spotify_aplicar_pendiente; echo "Hecho (si Spotify estaba abierto, se reiniciará al aplicar)";;
        *Atajos*) cmd_atajos ;;
        *Guía*) cmd_guia ;;
        *Actualizar*) cmd_actualizar ;;
        *Limpiar*) cmd_limpiar ;;
        *Estado*) cmd_estado; read -rp "Enter para cerrar…" ;;
    esac
}

ruta_desktop() { # ruta_desktop <id>: an app's .desktop file (~/.local wins, as in share/apps.py)
    local d
    for d in "$HOME/.local/share/applications" "$HOME/.local/share/flatpak/exports/share/applications" /var/lib/flatpak/exports/share/applications /usr/share/applications; do
        [ -f "$d/$1.desktop" ] && { echo "$d/$1.desktop"; return 0; }
    done
    return 1
}
cmd_app_rapida() { # app-rapida [lista]: opens the app chosen for Super+W; if none or it was uninstalled, the default browser
    if [ "${1:-}" = lista ]; then
        printf '{"actual":"%s","apps":' "${APP_RAPIDA:-auto}"; python3 "$SHARE/apps.py" --rapida; printf '}\n'; return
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
            hyprctl reload >/dev/null 2>&1; [ "$1" = generar ] || echo "  ✔ Atajos al día" ;;
        "") python3 "$SHARE/atajos.py" "$CFG/hypr/config/binds.lua" "$CFG/hypr/config/irokai-atajos.lua" "$ATAJOS_USUARIO" | elegir "Atajos (escribe para buscar)" >/dev/null ;;
        *) die "Uso: irokai atajos [cambiar <tecla> <nueva> | quitar <tecla> | restablecer <tecla>|todo]  (teclas como Super+Alt+K)" ;;
    esac
}
cmd_comunidad() { # comunidad: opens the Irokai Discord invite (help, people's desktops, news)
    source "$SHARE/tienda.conf" 2>/dev/null
    [ -n "${DISCORD:-}" ] || die "No hay enlace a la comunidad en esta versión"
    echo "  Comunidad de Irokai en Discord: ${c_b}$DISCORD${c_r}"
    [ -n "${WAYLAND_DISPLAY:-}${DISPLAY:-}" ] && { xdg-open "$DISCORD" >/dev/null 2>&1 & disown; }
    return 0
}
cmd_guia() {
    local g="$IROKAI_HOME/docs/guia/index.html"; [ -f "$g" ] || g="$HOME/Documentos/Guia-CachyOS/index.html"
    xdg-open "$g" >/dev/null 2>&1 &
    disown; return 0
}
# ─────────────────────── diagnostics, support and updates ───────────────────────
