# shellcheck shell=bash
# 色界 Irokai CLI module: Desktop (schema) settings from the command line.
# Sourced by bin/irokai (in file-name order, which is the original order: some modules set variables at load time).
# Uses the globals set up in bin/irokai: IROKAI_HOME, SHARE, CFG, USERCFG, STATE, CACHE, CONF and the settings in irokai.conf.

cmd_ajuste_shell() { # irokai ajuste lista | ver <key> | poner <key> <value> | restablecer <key|todo> | look [name]: desktop settings (Esquema.js)
    local f="$CFG/irokai/shell.json" r
    case "${1:-lista}" in
        lista|list)    if shell_vivo; then qs_ipc ajuste lista; else python3 -c 'import json,sys; [print(f"{k}={json.dumps(v)}") for k,v in json.load(open(sys.argv[1])).items()]' "$f" 2>/dev/null; fi ;;
        ver|get)       [ -n "${2:-}" ] || die "Uso: irokai ajuste ver <clave>"
                       if shell_vivo; then r="$(qs_ipc ajuste obtener "$2")"; [ -n "$r" ] && echo "$r" || die "No existe el ajuste $2"
                       else python3 -c 'import json,sys; print(json.dumps(json.load(open(sys.argv[1])).get(sys.argv[2])))' "$f" "$2"; fi ;;
        poner|set)     [ -n "${2:-}" ] && [ $# -ge 3 ] || die "Uso: irokai ajuste poner <clave> <valor>   (lista: irokai ajuste lista)"
                       shell_vivo || die "El escritorio no está en marcha: no se puede comprobar el valor"
                       # ("qs ipc call" parses an argument starting with "[" its own way; with a leading space it arrives intact)
                       local v="$3"; [[ "$v" == \[* ]] && v=" $v"
                       r="$(qs_ipc ajuste poner "$2" "$v")"; [[ "$r" == ok* ]] && echo "  ${c_g}✔${c_r} $2 = ${r#ok }" || die "${r#error: }" ;;
        restablecer|reset) shell_vivo || die "El escritorio no está en marcha"
                       r="$(qs_ipc ajuste restablecer "${2:-}")"; [ "$r" = ok ] && echo "  ${c_g}✔${c_r} ${2} como venía" || die "${r#error: }" ;;
        esquema)       qs_ipc ajuste esquema ;;
        look)          # no name: the next look, like Super+Shift+L
                       shell_vivo || die "El escritorio no está en marcha"
                       if [ -z "${2:-}" ]; then r="$(qs_ipc ajuste lookSiguiente)"; echo "  ${c_g}✔${c_r} Look: $r"
                       else r="$(qs_ipc ajuste look "$2")"; [ "$r" = ok ] && echo "  ${c_g}✔${c_r} Look: $2" || die "${r#error: } (muelle, islas, ventanas, minimal, kanji, cristal, obsidiana, terminal, zen, juego)"; fi ;;
        *)             die "Uso: irokai ajuste lista | ver <clave> | poner <clave> <valor> | restablecer <clave|todo> | look [nombre]" ;;
    esac
}
cmd_ajustes() { # quick settings menu
    source "$CONF"
    local o
    o=$(cat <<EOF | elegir "Ajustes de Irokai"
Estética automática según el fondo        [$ESTETICA_AUTO]
Colores sacados de cada fondo              [$PALETA_POR_FONDO]
Colores de Spotify                         [$SPOTIFY_COLORES]
Sonidos                                    [$SONIDOS · $SONIDOS_NIVEL · vol $SONIDOS_VOLUMEN]
Animaciones                                [$ANIMACIONES]
Cambiar el fondo solo cada…
Modo juego                                 [$(cat "$STATE/modo" 2>/dev/null || echo normal)]
Modo ahorro de batería
Rendimiento de los efectos                  [$RENDIMIENTO]
Energía automática (cargador/batería)       [$ENERGIA_AUTO]
Apps en la NVIDIA (si el monitor va a ella) [$GRAFICA_SIEMPRE]
Frecuencia de la pantalla (Hz)              [$(cat "$STATE/.hz" 2>/dev/null || echo max)]
Tiempo: ciudad o ubicación automática
Apps a juego (VS Code, Spotify, Discord)
Luz nocturna (filtro de luz azul)
Mover / añadir widgets del escritorio
Editar el archivo de ajustes
EOF
)
    case "$o" in
        *"Estética automática"*) [ "$ESTETICA_AUTO" = si ] && cmd_estilo auto no || cmd_estilo auto si ;;
        *"Colores sacados"*) [ "$PALETA_POR_FONDO" = si ] && conf_set PALETA_POR_FONDO no || conf_set PALETA_POR_FONDO si; echo "Hecho: se nota en el próximo fondo" ;;
        *"Colores de Spotify"*) [ "$SPOTIFY_COLORES" = fondo ] && conf_set SPOTIFY_COLORES estetica || conf_set SPOTIFY_COLORES fondo ;;
        *Sonidos*) local v; v=$(printf '%s\n' "si (normal)" "todo (también ventanas)" "no" "volumen 0.3" "volumen 0.6" "probar" | elegir "Sonidos")
                   case "$v" in si*) cmd_sonidos normal;; todo*) cmd_sonidos todo;; no) cmd_sonidos no;; "volumen "*) cmd_sonidos volumen "${v#volumen }";; probar) cmd_sonidos probar;; esac ;;
        *Animaciones*) cmd_animaciones ;;
        *"Cambiar el fondo"*) local m; m=$(printf '%s\n' 15 30 60 120 no | elegir "Minutos (no = desactivar)"); [ -n "$m" ] && cmd_fondo auto "$m" ;;
        *"Modo juego"*) cmd_modo alternar-juego ;;
        *"Modo ahorro"*) cmd_modo alternar-ahorro ;;
        *"Rendimiento de los efectos"*) local n; n=$(printf '%s\n' auto alto equilibrado ligero | elegir "Calidad de efectos"); [ -n "$n" ] && cmd_rendimiento "$n" ;;
        *"Energía automática"*) [ "$ENERGIA_AUTO" = si ] && conf_set ENERGIA_AUTO no || { conf_set ENERGIA_AUTO si; ENERGIA_AUTO=si; energia_auto; } ;;
        *"Frecuencia de la pantalla"*) cmd_hz menu ;;
        *"Apps en la NVIDIA"*) if [ "$GRAFICA_SIEMPRE" = si ]; then conf_set GRAFICA_SIEMPRE no; grafica_dedicada no; else conf_set GRAFICA_SIEMPRE si; grafica_dedicada si; fi
                            aviso "Gráfica" "Se nota en las apps que abras a partir de ahora" ;;
        *Tiempo*) local c; c=$(printf '%s\n' "Ubicación automática" "Escribir ciudad…" "Sincronizar ahora" | elegir "Tiempo")
                  case "$c" in Ubic*) cmd_tiempo auto ;; Escr*) local n; read -rp "Ciudad: " n; [ -n "$n" ] && cmd_tiempo ciudad "$n" ;; Sinc*) cmd_tiempo sincronizar ;; esac ;;
        *"Apps a juego"*) cmd_apps; read -rp "Pulsa Enter para cerrar" _ ;;
        *"Luz nocturna"*) night_light_toggle ;;
        *widgets*) widgets_edit; aviso "Widgets" "Arrastra los widgets con el ratón. Pulsa «Hecho» al terminar." ;;
        *"Editar el archivo"*) ${EDITOR:-micro} "$CONF" ;;
    esac
}
