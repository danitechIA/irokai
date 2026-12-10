# shellcheck shell=bash
# 色界 Irokai CLI module: Privacy, first run, minimise/restore, cleanup, status and help.
# Sourced by bin/irokai (in file-name order, which is the original order: some modules set variables at load time).
# Uses the globals set up in bin/irokai: IROKAI_HOME, SHARE, CFG, USERCFG, STATE, CACHE, CONF and the settings in irokai.conf.

contar_usuario() { # public "active users" counter (Discord, /usuarios): once a day, a random install id + the version.
    # No IP is stored, nothing about the machine. Off with «irokai privacidad off».
    [ -f "$STATE/sin-contador" ] || [ "${IROKAI_PRUEBAS:-}" = 1 ] || [ -z "${SERVIDOR:-}" ] && return 0
    local hoy id; hoy="$(date +%F)"
    [ "$(cat "$STATE/.contado" 2>/dev/null)" = "$hoy" ] && return 0
    [ -s "$STATE/.id-instalacion" ] || od -An -N16 -tx1 /dev/urandom | tr -d ' \n' > "$STATE/.id-instalacion"
    id="$(cat "$STATE/.id-instalacion")"
    curl -s --max-time 10 -H 'Content-Type: application/json' \
        -d "{\"id\":\"$id\",\"version\":\"$(cat "$IROKAI_HOME/VERSION" 2>/dev/null)\"}" "${SERVIDOR%/}/hola" >/dev/null \
        && echo "$hoy" > "$STATE/.contado"
}
cmd_privacidad() { # «irokai privacidad [on|off]»: the anonymous active-users counter
    case "${1:-}" in
        off|no) touch "$STATE/sin-contador"; echo "  ${c_g}✔${c_r} Irokai ya no avisa al contador de usuarios activos" ;;
        on|si|sí) rm -f "$STATE/sin-contador"; echo "  ${c_g}✔${c_r} Contador activado: gracias por dejarte contar" ;;
        *) [ -f "$STATE/sin-contador" ] && e="desactivado" || e="activado"
           echo "  Contador de usuarios activos: $e"
           echo "  Una vez al día Irokai manda un número aleatorio de esta instalación y su versión (sin IP ni nada de tu equipo)"
           echo "  para mostrar cuánta gente lo usa en el Discord. Cambiar: irokai privacidad on|off" ;;
    esac
}
primera_vez() { # first startup after installing: the Centre's guided welcome (size, bar and dock, look, weather, keybinds)
    [ -f "$STATE/.bienvenida-hecha" ] && return 0
    # wait until the desktop responds (the first time, on a slow PC, that takes a while) and only then mark it done:
    # if it never opens, it shows up at the next login
    ( for _ in $(seq 60); do shell_vivo && break; sleep 1; done
      sleep 2
      shell_panel_open centro bienvenida >/dev/null && \
          [ "$(qs_ipc panel estado)" = centro ] && touch "$STATE/.bienvenida-hecha" ) 8>&- 9>&- &   # 5-step wizard
}
cmd_minimizar() {   # Super+Alt+↓: hides the active window (like minimising on Windows)
    local a; a=$(hyprctl activewindow -j 2>/dev/null | python3 -c "import sys,json;d=json.load(sys.stdin);print(d.get('address',''))" 2>/dev/null)
    [ -n "$a" ] || return 0
    echo "$a" >> "$STATE/minimizadas"
    hyprctl dispatch 'hl.dsp.window.move({ workspace = "special:minimizadas", follow = false })' >/dev/null
}
restaurar_activa() { # the minimised group was shown (dock, Alt+Tab…): bring out ONLY the activated window
    python3 "$SHARE/minimizadas.py" restaurar-activa "$STATE/minimizadas"
}
cmd_restaurar() {   # Super+Alt+↑: brings the last minimised window to the current workspace
    local ws a; ws=$(hyprctl activeworkspace -j | python3 -c "import sys,json;print(json.load(sys.stdin)['id'])")
    a=$(hyprctl clients -j | python3 -c "
import sys, json, os
esc = [c['address'] for c in json.load(sys.stdin) if c['workspace']['name'] == 'special:minimizadas']
f = os.path.expanduser('$STATE/minimizadas'); pila = [l.strip() for l in open(f)] if os.path.exists(f) else []
pila = [x for x in pila if x in esc]
el = pila[-1] if pila else (esc[-1] if esc else '')
open(f, 'w').write(''.join(x + '\n' for x in pila if x != el))
print(el)")
    [ -n "$a" ] || { notify-send -a Irokai "No hay ventanas minimizadas" -t 1500 2>/dev/null; return 0; }
    hyprctl dispatch "hl.dsp.window.move({ workspace = \"$ws\", window = \"address:$a\" })" >/dev/null
}
limpiar_paquetes() { # orphans = nothing depends on them, but they may still be in use: list them and ask (default No)
    local huerf r; mapfile -t huerf < <(pacman -Qdtq 2>/dev/null)
    [ "${#huerf[@]}" -gt 0 ] || { echo "  No hay paquetes sin usar."; return 0; }
    echo "${c_b}Paquetes que ningún otro necesita (alguno puede que lo uses tú):${c_r}"
    pacman -Qi "${huerf[@]}" 2>/dev/null | awk -F': ' '/^(Name|Nombre) /{n=$2} /^(Description|Descripción) /{print "  " n ": " $2}'
    read -rp "  ¿Desinstalarlos? [s/N] " r
    [[ "$r" =~ ^[sSyY] ]] || { echo "  No se ha desinstalado nada."; return 0; }
    sudo pacman -Rns "${huerf[@]}"
}
cmd_limpiar() {
    [ "${1:-}" = paquetes ] && { limpiar_paquetes; return; }
    [ $# -eq 0 ] || die "Uso: irokai limpiar [paquetes]"     # (any extra argument used to clean anyway and ask for sudo)
    echo "${c_b}Limpiando…${c_r}"
    local antes; antes=$(df --output=used -B1M / | tail -1)
    # keeps the installed version and one older version of each package; uninstalling is a separate command that asks
    tiene paccache && sudo paccache -rk2 && sudo paccache -ruk0
    tiene paru && paru -Sc --noconfirm >/dev/null 2>&1
    rm -rf "$HOME/.cache/paru/clone"/* 2>/dev/null
    sudo journalctl --vacuum-time=2weeks >/dev/null 2>&1
    find "$HOME/.cache/thumbnails" -type f -atime +30 -delete 2>/dev/null
    local r; r="$(python3 "$SHARE/limpiar_cache.py" "$WALLS" 2>/dev/null)" && [ "${r%% *}" != 0 ] && \
        echo "  Caché de Irokai: ${r%% *} archivos de fondos que ya no existen (${r#* } MB)"
    local despues; despues=$(df --output=used -B1M / | tail -1)
    echo "${c_g}✔ Liberados $(( antes - despues )) MB${c_r}"
    local n; n="$(pacman -Qdtq 2>/dev/null | wc -l)"; [ "$n" = 0 ] || echo "  Hay $n paquetes que nada necesita: míralos con «irokai limpiar paquetes»."
}
cmd_estado() {
    local e; e="$(cmd_estilo actual)"; (cargar_estilo "$e"; echo "  ${c_b}Estética${c_r}     $SIMBOLO $NOMBRE")
    echo "  ${c_b}Fondo${c_r}        $(basename "$(cat "$STATE/fondo" 2>/dev/null)")"
    [ -f "$STATE/animado" ] && echo "  ${c_b}Animado${c_r}      $(basename "$(cat "$STATE/animado")")"
    echo "  ${c_b}Colores${c_r}      $(color_scheme_get)"
    echo "  ${c_b}Animaciones${c_r}  $ANIMACIONES"
    echo "  ${c_b}Sonidos${c_r}      $SONIDOS ($SONIDOS_NIVEL, vol $SONIDOS_VOLUMEN)"
    echo "  ${c_b}Pantallas${c_r}    $(cat "$CFG/hypr/.modo-pantallas" 2>/dev/null || echo ambas)"
    echo "  ${c_b}Modo${c_r}         $(cat "$STATE/modo" 2>/dev/null || echo normal) · gráfica: $([ "$GRAFICA_SIEMPRE" = si ] && echo "NVIDIA siempre" || echo "NVIDIA en modo juego")"
    echo "  ${c_b}Fondos${c_r}       $(lista_fondos | wc -l) fijos · $(lista_animados | wc -l) animados en $WALLS"
}

ayuda() {
cat <<EOF
${c_a}色界 Irokai${c_r} — control del escritorio

  ${c_b}irokai menu${c_r}                     menú con todo (Super+M)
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
