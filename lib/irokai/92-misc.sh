# shellcheck shell=bash
# 色界 Irokai CLI module: Privacy, first run, minimise/restore, cleanup, status and help.
# Sourced by bin/irokai (in file-name order, which is the original order: some modules set variables at load time).
# Uses the globals set up in bin/irokai: IROKAI_HOME, SHARE, CFG, USERCFG, STATE, CACHE, CONF and the settings in irokai.conf.

contar_usuario() { # public "active users" counter (Discord, /usuarios): once a day, a random install id + the version.
    # No IP is stored, nothing about the machine. Off with «irokai privacidad off».
    [ -f "$STATE/sin-contador" ] || [ "${IROKAI_PRUEBAS:-}" = 1 ] || [ -z "${SERVIDOR:-}" ] && return 0
    # once a day, and again as soon as the version changes (updated today: the panel sees the new one now, not tomorrow)
    local hoy id; hoy="$(date +%F) $(cat "$IROKAI_HOME/VERSION" 2>/dev/null)"
    [ "$(cat "$STATE/.contado" 2>/dev/null)" = "$hoy" ] && return 0
    [ -s "$STATE/.id-instalacion" ] || od -An -N16 -tx1 /dev/urandom | tr -d ' \n' > "$STATE/.id-instalacion"
    id="$(cat "$STATE/.id-instalacion")"
    curl -s --max-time 10 -H 'Content-Type: application/json' \
        -d "{\"id\":\"$id\",\"version\":\"$(cat "$IROKAI_HOME/VERSION" 2>/dev/null)\"}" "${SERVIDOR%/}/hola" >/dev/null \
        && echo "$hoy" > "$STATE/.contado"
}
cmd_privacidad() { # «irokai privacidad [on|off]»: the anonymous active-users counter
    case "${1:-}" in
        off|no) touch "$STATE/sin-contador"; hecho "Irokai ya no avisa al contador de usuarios activos" ;;
        on|si|sí) rm -f "$STATE/sin-contador"; hecho "Contador activado: gracias por dejarte contar" ;;
        *) [ -f "$STATE/sin-contador" ] && e="desactivado" || e="activado"
           di "  " "Contador de usuarios activos: $(L "$e")"
           di "  " "Una vez al día Irokai manda un número aleatorio de esta instalación y su versión (sin IP ni nada de tu equipo)"
           di "  " "para mostrar cuánta gente lo usa en el Discord. Cambiar: irokai privacidad on|off" ;;
    esac
}
entrada_nueva() { # first time in this session? (its Wayland socket is created again at each login)
    local z="${XDG_RUNTIME_DIR:-}/${WAYLAND_DISPLAY:-}" m f="${XDG_RUNTIME_DIR:-}/irokai-entrada"
    [ -S "$z" ] || return 1
    m="$(stat -c '%i %Y' "$z")"; [ "$(cat "$f" 2>/dev/null)" = "$m" ] && return 1
    echo "$m" > "$f"
}
primera_vez() { # first startup after installing: the Centre's guided welcome (size, bar and dock, look, weather, keybinds)
    [ -f "$STATE/.bienvenida-hecha" ] && return 0
    # wait until the desktop responds (the first time, on a slow PC, that takes a while) and only then mark it done:
    # if it never opens, it shows up at the next login
    ( for _ in $(seq 60); do shell_vivo && break; sleep 1; done
      sleep 2
      for _ in $(seq 120); do [ -z "$(qs_ipc panel estado)" ] && break; sleep 1; done      # not on top of what you just opened
      shell_panel_open centro bienvenida >/dev/null && \
          [ "$(qs_ipc panel estado)" = centro ] && touch "$STATE/.bienvenida-hecha" ) 8>&- 9>&- &   # 5-step wizard
}
cmd_compositor() { # «irokai compositor [preparar|quitar|ver <niri|sway|labwc|wayfire>]»: Irokai on other Wayland compositors
    if [ $# -gt 0 ] && [ "$1" != lista ]; then python3 "$SHARE/compositores.py" "$@"; return; fi
    di "  " "Hyprland: es el de Irokai, ya viene preparado"
    python3 "$SHARE/compositores.py" lista | while IFS='|' read -r n i p; do
        if [ "$i" = no ]; then di "  " "$n: no está instalado"
        elif [ "$p" = preparado ]; then hecho "$n: preparado (quitarlo: irokai compositor quitar $n)"
        else di "  " "$n: instalado · irokai compositor preparar $n"; fi
    done
    di "  " "Experimental: fuera de Hyprland van la barra, el dock, los paneles, los widgets, los fondos y la luz nocturna"
    di "  " "(con gammastep); el ratón, el teclado y elegir pantallas, en sway y niri. Las animaciones de ventanas son solo de Hyprland."
}
cmd_minimizar() {   # Super+Alt+↓: hides the active window (like minimising on Windows)
    [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ] || { [ "$(qs_ipc pantalla minimizar)" != no ] || notify-send -a Irokai "$(t "Este compositor no sabe minimizar")" -t 2000 2>/dev/null; return 0; }
    local a; a=$(hyprctl activewindow -j 2>/dev/null | python3 -c "import sys,json;d=json.load(sys.stdin);print(d.get('address',''))" 2>/dev/null)
    [ -n "$a" ] || return 0
    echo "$a" >> "$STATE/minimizadas"
    hyprctl dispatch 'hl.dsp.window.move({ workspace = "special:minimizadas", follow = false })' >/dev/null
}
restaurar_activa() { # the minimised group was shown (dock, Alt+Tab…): bring out ONLY the activated window
    python3 "$SHARE/minimizadas.py" restaurar-activa "$STATE/minimizadas"
}
cmd_restaurar() {   # Super+Alt+↑: brings the last minimised window to the current workspace
    compositor_vivo || hypr_o_salir
    [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ] || { [ "$(qs_ipc pantalla restaurar)" = ok ] || notify-send -a Irokai "$(t "No hay ventanas minimizadas")" -t 1500 2>/dev/null; return 0; }
    local ws a; ws=$(hyprctl activeworkspace -j | python3 -c "import sys,json;print(json.load(sys.stdin)['id'])")
    a=$(hyprctl clients -j | python3 -c "
import sys, json, os
esc = [c['address'] for c in json.load(sys.stdin) if c['workspace']['name'] == 'special:minimizadas']
f = os.path.expanduser('$STATE/minimizadas'); pila = [l.strip() for l in open(f)] if os.path.exists(f) else []
pila = [x for x in pila if x in esc]
el = pila[-1] if pila else (esc[-1] if esc else '')
open(f, 'w').write(''.join(x + '\n' for x in pila if x != el))
print(el)")
    [ -n "$a" ] || { notify-send -a Irokai "$(t "No hay ventanas minimizadas")" -t 1500 2>/dev/null; return 0; }
    hyprctl dispatch "hl.dsp.window.move({ workspace = \"$ws\", window = \"address:$a\" })" >/dev/null
}
limpiar_paquetes() { # orphans = nothing depends on them, but they may still be in use: list them and ask (default No)
    tiene pacman || { case "$(bash "$SHARE/distro.sh" familia)" in
        fedora) di "  " "Aquí lo hace tu sistema: sudo dnf autoremove" ;; debian) di "  " "Aquí lo hace tu sistema: sudo apt autoremove" ;;
        void) di "  " "Aquí lo hace tu sistema: sudo xbps-remove -Oo" ;;
        *) di "  " "Aquí lo hace el gestor de paquetes de tu sistema" ;; esac; return 0; }
    local huerf; mapfile -t huerf < <(pacman -Qdtq 2>/dev/null)
    [ "${#huerf[@]}" -gt 0 ] || { di "  " "No hay paquetes sin usar."; return 0; }
    di "${c_b}" "Paquetes que ningún otro necesita (alguno puede que lo uses tú):"
    pacman -Qi "${huerf[@]}" 2>/dev/null | awk -F': ' '/^(Name|Nombre) /{n=$2} /^(Description|Descripción) /{print "  " n ": " $2}'
    si_o_no "¿Desinstalarlos?" || { di "  " "No se ha desinstalado nada."; return 0; }
    sudo pacman -Rns "${huerf[@]}"
}
cmd_limpiar() {
    [ "${1:-}" = paquetes ] && { limpiar_paquetes; return; }
    [ $# -eq 0 ] || die "Uso: irokai limpiar [paquetes]"     # (any extra argument used to clean anyway and ask for sudo)
    di "${c_b}" "Limpiando…"
    local antes; antes=$(df --output=used -B1M / | tail -1)
    # keeps the installed version and one older version of each package; uninstalling is a separate command that asks
    tiene paccache && sudo paccache -rk2 && sudo paccache -ruk0
    tiene paru && paru -Sc --noconfirm >/dev/null 2>&1
    rm -rf "$HOME/.cache/paru/clone"/* 2>/dev/null
    sudo journalctl --vacuum-time=2weeks >/dev/null 2>&1
    find "$HOME/.cache/thumbnails" -type f -atime +30 -delete 2>/dev/null
    local r; r="$(python3 "$SHARE/limpiar_cache.py" "$WALLS" 2>/dev/null)" && [ "${r%% *}" != 0 ] && \
        di "  " "Caché de Irokai: ${r%% *} archivos de fondos que ya no existen (${r#* } MB)"
    local despues; despues=$(df --output=used -B1M / | tail -1)
    hecho "Liberados $(( antes - despues )) MB"
    local n; n="$(pacman -Qdtq 2>/dev/null | wc -l)"; [ "$n" = 0 ] || di "  " "Hay $n paquetes que nada necesita: míralos con «irokai limpiar paquetes»."
}
cmd_estado() {
    fila() { local n; n="$(L "$1")"; printf '  %s%s%s%*s %s\n' "$c_b" "$n" "$c_r" $((12 - ${#n})) "" "$2"; }     # (padding by letters: printf %-12s counts bytes and "Estética" came out one short)
    local e; e="$(cmd_estilo actual)"; (cargar_estilo "$e"; fila "Estética" "$SIMBOLO $NOMBRE")
    fila "Fondo" "$(basename "$(cat "$STATE/fondo" 2>/dev/null)")"
    [ -f "$STATE/animado" ] && fila "Animado" "$(basename "$(cat "$STATE/animado")")"
    fila "Colores" "$(L "$(color_scheme_get)")"
    fila "Animaciones" "$(L "$ANIMACIONES")"
    fila "Sonidos" "$(L "$SONIDOS") ($(L "$SONIDOS_NIVEL"), vol $SONIDOS_VOLUMEN)"
    fila "Pantallas" "$(L "$(cat "$CFG/hypr/.modo-pantallas" 2>/dev/null || echo ambas)")"
    fila "Modo" "$(L "$(cat "$STATE/modo" 2>/dev/null || echo normal)") · $([ "$GRAFICA_SIEMPRE" = si ] && L "gráfica: NVIDIA siempre" || L "gráfica: NVIDIA en modo juego")"
    fila "Fondos" "$(L "$(lista_fondos | wc -l) fijos · $(lista_animados | wc -l) animados en $WALLS")"
}

ayuda() {
[ "$IDIOMA" != en ] || { ayuda_en; return; }
cat <<EOF
${c_a}色界 Irokai${c_r} — control del escritorio

  ${c_b}irokai menu${c_r}                     menú con todo (Super+M)
  ${c_b}irokai escritorio${c_r} [lista|poner <id>|siguiente|azar]   escritorios enteros ya hechos: barra, widgets, colores…
  ${c_b}irokai perfil${c_r} [lista|guardar|poner|renombrar|borrar] <nombre>   los tuyos
  ${c_b}irokai estilo${c_r} [nombre|lista|nuevo X|auto si/no]
  ${c_b}irokai fondo${c_r} [aleatorio|siguiente|anterior|categorias|<categoría>|<archivo>|auto 30|auto no]
  ${c_b}irokai fondo añadir${c_r} <imagen|carpeta|enlace>   añade tus fondos: su estética se crea sola
  ${c_b}irokai animado${c_r} [elegir|aleatorio|siguiente|parar|lista|<vídeo>]
  ${c_b}irokai pantallas${c_r} [menu|externa|portatil|ambas|espejo|izquierda|derecha|arriba|abajo]
  ${c_b}irokai escritorio-gpu${c_r} [auto|integrada|dedicada]   qué gráfica dibuja el escritorio (auto: la que tenga el monitor)
  ${c_b}irokai diagnostico${c_r}                comprueba que todo va bien y dice cómo arreglar lo que falle
  ${c_b}irokai contrato${c_r}                   ¿Hyprland y Quickshell siguen ofreciendo todo lo que usa Irokai?
  ${c_b}irokai soporte${c_r}                    informe para soporte (sin datos personales), copiado al portapapeles
  ${c_b}irokai actualizar${c_r} [irokai <zip>]   sistema al día y versión nueva de Irokai (firmada)
  ${c_b}irokai ecualizador${c_r} [perfil]         perfiles de EasyEffects (si lo tienes): sin nada, la lista
  ${c_b}irokai teclado${c_r} [es,us | sistema]     idiomas del teclado (Alt+Mayús cambia); sistema = el de tu Hyprland
  ${c_b}irokai bateria${c_r} [limite 80 | permiso]   cargar solo hasta un % (la batería dura más años)
  ${c_b}irokai raton${c_r} [velocidad 0.3 | aceleracion si|no | natural si|no | toque si|no | sistema]  ratón y touchpad
  ${c_b}irokai volver${c_r}                     vuelve a la versión de Irokai de antes de la última actualización
  ${c_b}irokai animaciones${c_r} [auto|fluida|suave|rapida|rebote|dramatica|minima]
  ${c_b}irokai modo${c_r} [juego|ahorro|normal]      rendimiento máximo o más batería
  ${c_b}irokai ajustes${c_r}                       todos los ajustes en un menú
  ${c_b}irokai rendimiento${c_r} [auto|alto|equilibrado|ligero]  calidad de efectos (menos GPU)
  ${c_b}irokai tiempo${c_r} [sincronizar|ciudad <nombre>|auto]  el tiempo de los widgets
  ${c_b}irokai apps${c_r}                          VS Code, Spotify y Discord a juego (opcional)
  ${c_b}irokai selector${c_r}                     carrusel de fondos (o Super + mantener N)
  ${c_b}irokai buscar${c_r}                        buscador de apps y control del dock (o Super+S)
  ${c_b}irokai dock${c_r} [poner|quitar|subir|bajar <app>]  apps fijadas abajo
  ${c_b}irokai discord${c_r} [activar|desactivar]   Discord (Vesktop) con los colores de cada fondo
  ${c_b}irokai vscode${c_r} [es]                    VS Code configurado (es: en español)
  ${c_b}irokai sonidos${c_r} [si|no|todo|normal|volumen 0.4|probar]
  ${c_b}irokai captura${c_r} [zona|pantalla]       copia una zona, o guarda la pantalla entera
  ${c_b}irokai color${c_r} [ver]                    cuentagotas: copia el color que pulses (ver: solo lo escribe)
  ${c_b}irokai demo${c_r} [--grabar video.mp4]   enseña todo solo (para grabar vídeos)
  ${c_b}irokai originales${c_r}                 genera los fondos originales de Irokai (arte propio)
  ${c_b}irokai spotify-tema${c_r} [activar|desactivar]   tema de Spotify a juego (opcional, lee el aviso)
  ${c_b}irokai japones${c_r}                    activa escribir en japonés (Ctrl+Espacio)
  ${c_b}irokai fondos buscar${c_r} <tema> [--anime] [--estetica X]   busca y baja fondos de Wallhaven (SFW)
  ${c_b}irokai arranque${c_r} [listar|apagar <id>|encender <id>|anadir <app.desktop>]   apps que arrancan al iniciar sesión
  ${c_b}irokai animados buscar${c_r} <tema> [--cantidad N]     busca y baja fondos animados (MotionBGs, Full HD)
  ${c_b}irokai fondos${c_r} [packs|descargar]     baja packs de fondos de la comunidad
  ${c_b}irokai atajos${c_r} · ${c_b}irokai guia${c_r} · ${c_b}irokai comunidad${c_r} (Discord) · ${c_b}irokai estado${c_r} · ${c_b}irokai actualizar${c_r} · ${c_b}irokai limpiar${c_r}

  Atajos cortos: ${c_b}menu, estilo, fondo, animado, pantallas${c_r}
EOF
}
ayuda_en() {   # same commands, same order (test_idioma_terminal.py compares them)
cat <<EOF
${c_a}色界 Irokai${c_r} — desktop control (the commands are in Spanish; this is what they do)

  ${c_b}irokai menu${c_r}                     menu with everything (Super+M)
  ${c_b}irokai escritorio${c_r} [lista|poner <id>|siguiente|azar]   complete ready-made desktops: bar, widgets, colours… (list, set, next, random)
  ${c_b}irokai perfil${c_r} [lista|guardar|poner|renombrar|borrar] <name>   your own (list, save, set, rename, delete)
  ${c_b}irokai estilo${c_r} [name|lista|nuevo X|auto si/no]   looks (list, new, automatic yes/no)
  ${c_b}irokai fondo${c_r} [aleatorio|siguiente|anterior|categorias|<category>|<file>|auto 30|auto no]   wallpaper (random, next, previous, categories, every 30 min)
  ${c_b}irokai fondo añadir${c_r} <image|folder|link>   add your wallpapers: their look is created by itself
  ${c_b}irokai animado${c_r} [elegir|aleatorio|siguiente|parar|lista|<video>]   animated wallpaper (pick, random, next, stop, list)
  ${c_b}irokai pantallas${c_r} [menu|externa|portatil|ambas|espejo|izquierda|derecha|arriba|abajo]   displays (external, laptop, both, mirror, left, right, above, below)
  ${c_b}irokai escritorio-gpu${c_r} [auto|integrada|dedicada]   which GPU draws the desktop (auto: the one with the monitor)
  ${c_b}irokai diagnostico${c_r}                checks that everything is fine and says how to fix what is not
  ${c_b}irokai contrato${c_r}                   do Hyprland and Quickshell still offer everything Irokai uses?
  ${c_b}irokai soporte${c_r}                    support report (no personal data), copied to the clipboard
  ${c_b}irokai actualizar${c_r} [irokai <zip>]   updates the system and Irokai (signed)
  ${c_b}irokai ecualizador${c_r} [profile]        EasyEffects profiles (if installed): with nothing, the list
  ${c_b}irokai teclado${c_r} [es,us | sistema]     keyboard layouts (Alt+Shift switches); sistema = your Hyprland's
  ${c_b}irokai bateria${c_r} [limite 80 | permiso]   charge only up to a % (the battery lasts more years)
  ${c_b}irokai raton${c_r} [velocidad 0.3 | aceleracion si|no | natural si|no | toque si|no | sistema]  mouse and touchpad (speed, acceleration, natural scroll, tap)
  ${c_b}irokai volver${c_r}                     goes back to the Irokai version from before the last update
  ${c_b}irokai animaciones${c_r} [auto|fluida|suave|rapida|rebote|dramatica|minima]   animations
  ${c_b}irokai modo${c_r} [juego|ahorro|normal]      maximum performance or more battery
  ${c_b}irokai ajustes${c_r}                       every setting in a menu
  ${c_b}irokai rendimiento${c_r} [auto|alto|equilibrado|ligero]  effects quality (less GPU)
  ${c_b}irokai tiempo${c_r} [sincronizar|ciudad <name>|auto]  the widgets' weather
  ${c_b}irokai apps${c_r}                          matching VS Code, Spotify and Discord (optional)
  ${c_b}irokai selector${c_r}                     wallpaper carousel (or hold Super+N)
  ${c_b}irokai buscar${c_r}                        app search and dock control (or Super+S)
  ${c_b}irokai dock${c_r} [poner|quitar|subir|bajar <app>]  pinned apps (add, remove, move)
  ${c_b}irokai discord${c_r} [activar|desactivar]   Discord (Vesktop) in each wallpaper's colours (on, off)
  ${c_b}irokai vscode${c_r} [es]                    VS Code set up (es: in Spanish)
  ${c_b}irokai sonidos${c_r} [si|no|todo|normal|volumen 0.4|probar]   sounds
  ${c_b}irokai captura${c_r} [zona|pantalla]       copies an area, or saves the whole screen
  ${c_b}irokai color${c_r} [ver]                    colour picker: copies the colour you click (ver: only prints it)
  ${c_b}irokai demo${c_r} [--grabar video.mp4]   shows everything by itself (to record videos)
  ${c_b}irokai originales${c_r}                 generates Irokai's original wallpapers (our own art)
  ${c_b}irokai spotify-tema${c_r} [activar|desactivar]   matching Spotify theme (optional, read the notice)
  ${c_b}irokai japones${c_r}                    turns on typing in Japanese (Ctrl+Space)
  ${c_b}irokai fondos buscar${c_r} <topic> [--anime] [--estetica X]   finds and downloads wallpapers from Wallhaven (SFW)
  ${c_b}irokai arranque${c_r} [listar|apagar <id>|encender <id>|anadir <app.desktop>]   apps that start at login (list, off, on, add)
  ${c_b}irokai animados buscar${c_r} <topic> [--cantidad N]     finds and downloads animated wallpapers (MotionBGs, Full HD)
  ${c_b}irokai fondos${c_r} [packs|descargar]     downloads community wallpaper packs
  ${c_b}irokai atajos${c_r} (shortcuts) · ${c_b}irokai guia${c_r} (guide) · ${c_b}irokai comunidad${c_r} (Discord) · ${c_b}irokai estado${c_r} (status) · ${c_b}irokai actualizar${c_r} (update) · ${c_b}irokai limpiar${c_r} (clean up)

  Short commands: ${c_b}menu, estilo, fondo, animado, pantallas${c_r}
EOF
}
