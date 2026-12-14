# shellcheck shell=bash
# 色界 Irokai CLI module: Centre data (JSON), the "_ajuste" setter, recording, OCR, refresh rate.
# Sourced by bin/irokai (in file-name order, which is the original order: some modules set variables at load time).
# Uses the globals set up in bin/irokai: IROKAI_HOME, SHARE, CFG, USERCFG, STATE, CACHE, CONF and the settings in irokai.conf.

centro_json() { # full state for the Control Centre panel (Super+M)
    source "$CONF"
    local e; e="$(cat "$STATE/estilo" 2>/dev/null)"
    {
        printf '{"estilo":"%s","modo":"%s","nivel":"%s","hz":"%s",' "$e" "$(cat "$STATE/modo" 2>/dev/null || echo normal)" "$(cat "$STATE/.nivel" 2>/dev/null)" "$(cat "$STATE/.hz" 2>/dev/null || echo max)"
        printf '"hzs":"%s",' "$(hz_disponibles)"
        # the update channel, so the Centre can show that you're on beta
        printf '"canal":"%s",' "$(canal_efectivo)"
        # Centre header: current wallpaper (name, whether it's animated), its look and the greeting thumbnail
        local src nom; src="$(cat "$STATE/animado" 2>/dev/null)"; [ -n "$src" ] || src="$(cat "$STATE/fondo" 2>/dev/null)"
        nom="$(basename "${src%.*}" | sed -E 's/[-_]+/ /g; s/ ?(live wallpaper|wallpaper|moewalls com)//g; s/"//g' | cut -c1-40)"
        printf '"fondo":"%s","animado":%s,"kanji":"%s","nombreEst":"%s","logo":"%s",' "$nom" "$([ -f "$STATE/animado" ] && echo true || echo false)" \
            "$(kanji_de "$e")" "$(NOMBRE=; cargar_estilo "$e" 2>/dev/null; echo "${NOMBRE:-$e}")" "$CFG/fastfetch/logo.png"
        # displays (bin/pantallas): saved mode, where the external one is and whether one is connected
        printf '"pantallas":{"modo":"%s","pos":"%s","externa":%s},' "$(cat "$HOME/.config/hypr/.modo-pantallas" 2>/dev/null || echo ambas)" \
            "$(cat "$HOME/.config/hypr/.posicion-pantalla" 2>/dev/null || echo derecha)" "$(hyprctl monitors all -j 2>/dev/null | python3 -c 'import sys,json;print("true" if len(json.load(sys.stdin))>1 else "false")' 2>/dev/null || echo false)"
        printf '"extra":{"WIDGETS_SIEMPRE":"%s","SONIDOS_NIVEL":"%s","SONIDOS_VOLUMEN":"%s","SPOTIFY_COLORES":"%s","FONDO_AUTO":"%s","TECLADO":"%s","BATERIA_LIMITE":"%s","BATERIA_PUEDE":"%s","RATON_VELOCIDAD":"%s","RATON_ACELERACION":"%s","RATON_NATURAL":"%s","RATON_TOQUE":"%s","TOUCHPAD":"%s","REDUCIR_ANIM":"%s","COLORES_FIJOS":"%s","FONDOS_SOLO_FAVORITOS":"%s","COLORES_INTENSIDAD":"%s","COLORES_ACENTO":"%s","COLORES_PROPIOS":"%s","FONDO_MANANA":"%s","FONDO_TARDE":"%s","FONDO_NOCHE":"%s","CARPETA_FONDOS":"%s"},' \
            "$([ -f "$STATE/.widgets-siempre" ] && echo si || echo no)" "${SONIDOS_NIVEL:-normal}" "${SONIDOS_VOLUMEN:-0.5}" "${SPOTIFY_COLORES:-fondo}" "${FONDO_AUTO:-no}" "$(hyprctl getoption input:kb_layout 2>/dev/null | sed -n 's/^str: //p' | tr -cd 'a-z,')" "$(f="$(bateria_archivo)" && cat "$f" 2>/dev/null)" "$(f="$(bateria_archivo)" && { [ -w "$f" ] && echo si || echo permiso; } || echo no)" "$(hyprctl getoption input:sensitivity 2>/dev/null | sed -n 's/^float: //p' | tr -cd '0-9.-')" "$(hyprctl getoption input:accel_profile 2>/dev/null | grep -q '^str: flat' && echo no || echo si)" "$(hyprctl getoption input:touchpad:natural_scroll 2>/dev/null | grep -q '^bool: true' && echo si || echo no)" "$(hyprctl getoption input:touchpad:tap_to_click 2>/dev/null | grep -q '^bool: true' && echo si || echo no)" "$(hyprctl devices -j 2>/dev/null | grep -qi '"name": "[^"]*touchpad' && echo si || echo no)" "${REDUCIR_ANIM:-no}" "$(colores_fijos >/dev/null && echo si || echo no)" "${FONDOS_SOLO_FAVORITOS:-no}" "${COLORES_INTENSIDAD:-$([ "$PALETA_VIVA" = si ] && echo intensa || echo normal)}" "${COLORES_ACENTO:-primary}" "${COLORES_PROPIOS:-}" "${FONDO_MANANA:-}" "${FONDO_TARDE:-}" "${FONDO_NOCHE:-}" "${WALLS//\"/}"
        printf '"historial":[%s],' "$(cmd_historial lista | while IFS=$'\t' read -r i m h; do printf '["%s","%s","%s"],' "$(jstr "$i")" "$(jstr "$m")" "$(jstr "$h")"; done | sed 's/,$//')"
        printf '"perfiles":[%s],' "$(cmd_perfil lista | while IFS= read -r p; do printf '"%s",' "${p//\"/}"; done | sed 's/,$//')"
        printf '"categorias":[%s],' "$(for d in "$WALLS"/*/; do d="${d%/}"; d="${d##*/}"; [ "$d" = animados ] || printf '"%s",' "${d//\"/}"; done | sed 's/,$//')"
        printf '"conf":{"ESTETICA_AUTO":"%s","PALETA_POR_FONDO":"%s","SONIDOS":"%s","AVISOS":"%s","ENERGIA_AUTO":"%s","GRAFICA_SIEMPRE":"%s","RENDIMIENTO":"%s","ANIMACIONES":"%s","PALETA_VIVA":"%s","BLOQUEO_VACIO":"%s","ESCALA_PORTATIL":"%s","ESCALA_EXTERNA":"%s","TERMINAL_LEGIBLE":"%s","PERFIL_EXTERNA":"%s","PERFIL_PORTATIL":"%s","PERFIL_DIA":"%s","PERFIL_NOCHE":"%s"},' \
            "$ESTETICA_AUTO" "$PALETA_POR_FONDO" "$SONIDOS" "${AVISOS:-si}" "$ENERGIA_AUTO" "$GRAFICA_SIEMPRE" "$RENDIMIENTO" "$ANIMACIONES" "${PALETA_VIVA:-no}" "$BLOQUEO_VACIO" "${ESCALA_PORTATIL:-auto}" "${ESCALA_EXTERNA:-auto}" "${TERMINAL_LEGIBLE:-si}" "$(jstr "${PERFIL_EXTERNA:-}")" "$(jstr "${PERFIL_PORTATIL:-}")" "$(jstr "${PERFIL_DIA:-}")" "$(jstr "${PERFIL_NOCHE:-}")"
        # colour palettes (irokai paleta): the chosen one and the gallery [id, name, origin, primary, surface, tertiary]
        printf '"editando":%s,' "$([ -f "$STATE/paleta-borrador.json" ] && echo true || echo false)"
        [ -f "$STATE/paleta-borrador.json" ] && printf '"borrador":%s,' "$(python3 "$SHARE/paleta_editor.py" ver "$STATE/paleta-borrador.json" 2>/dev/null || echo null)"
        printf '"paletaTerminal":"%s","rotarCada":"%s","paleta":"%s","paletas":[%s],' "$(jstr "${COLORES_TERMINAL:-}")" "$(jstr "${COLORES_ROTAR_CADA:-no}")" "$(jstr "$(paleta_elegida)")" "$(paleta_lista | while IFS=$'\t' read -r i n o a b t m; do printf '["%s","%s","%s","%s","%s","%s","%s"],' "$(jstr "$i")" "$(jstr "$n")" "$o" "$a" "$b" "$t" "$m"; done | sed 's/,$//')"
        printf '"energia":"%s","gpu":"%s",' "$(powerprofilesctl get 2>/dev/null)" "$(escritorio_dedicada && echo dedicada || echo integrada)"   # Energy profile and Dedicated GPU rows
        printf '"actualizacion":"%s",' "$(cat "$STATE/.actualizacion" 2>/dev/null)"
        printf '"canal":"%s",' "$(canal_efectivo 2>/dev/null || echo estable)"   # the "Channel" row needs it
        printf '"grabando":%s,"claro":%s,"probando":%s,"estilos":[' "$([ -f "$STATE/.grabando" ] && echo true || echo false)" "$([ -f "$STATE/.claro" ] && echo true || echo false)" "$([ -f "$STATE/.tienda-probando" ] && echo true || echo false)"
        local x primero=1
        for x in $(lista_estilos); do
            ( cargar_estilo "$x" && printf '%s{"id":"%s","n":"%s","d":"%s","a":"%s","k":"%s","p":"%s"}' "$([ $primero = 1 ] || echo ,)" "$x" "$(jstr "$NOMBRE")" "$(jstr "$DESCRIPCION")" "${ACENTO:-c62828}" "$(jstr "$( [ -n "$KANJI" ] && [ "${#KANJI}" -le 2 ] && echo "$KANJI" || kanji_de "$x")")" "$(grep -oE '#[0-9A-Fa-f]{6}' <<< "$PALETA" | head -6 | tr '\n' ' ')" ) && primero=0
        done
        printf '],"atajos":'
        python3 "$SHARE/atajos.py" --json "$CFG/hypr/config/binds.lua" "$CFG/hypr/config/irokai-atajos.lua" "$ATAJOS_USUARIO" 2>/dev/null || printf '[]'
        printf '}\n'
    }
}
ajuste() { # ajuste KEY VALUE: what the panel changes, each key with its side effects
    case "$1" in
        SONIDOS)          cmd_sonidos "$2" >/dev/null ;;
        ANIMACIONES)      cmd_animaciones "$2" >/dev/null ;;
        RENDIMIENTO)      cmd_rendimiento "$2" >/dev/null ;;
        energia)          cmd_energia "$2" ;;
        GRAFICA_SIEMPRE)  conf_set GRAFICA_SIEMPRE "$2"; grafica_dedicada "$2" ;;
        ENERGIA_AUTO)     conf_set ENERGIA_AUTO "$2"; ENERGIA_AUTO="$2"; energia_auto ;;
        PALETA_VIVA)      grep -q "^PALETA_VIVA=" "$CONF" || echo "PALETA_VIVA=$2" >> "$CONF"; conf_set PALETA_VIVA "$2"; PALETA_VIVA="$2"
                          rm -f "$STATE/.rapido-ultimo"; colores_rapidos "$(imagen_actual)"; aplicar_estilo "$(cat "$STATE/estilo")" ;;
        ESTETICA_AUTO|PALETA_POR_FONDO|AVISOS) grep -q "^$1=" "$CONF" || echo "$1=$2" >> "$CONF"; conf_set "$1" "$2" ;;
        modo)             cmd_modo "$2" >/dev/null ;;
        hz)               cmd_hz "$2" >/dev/null ;;
        PANTALLAS_MODO)   case "$2" in externa|portatil|ambas|espejo) "$IROKAI_HOME/bin/pantallas" "$2" >/dev/null ;; *) return 1 ;; esac ;;
        PANTALLA_POS)     case "$2" in izquierda|derecha|arriba|abajo) "$IROKAI_HOME/bin/pantallas" "$2" >/dev/null ;; *) return 1 ;; esac ;;
        SONIDOS_NIVEL)    case "$2" in normal|todo) cmd_sonidos "$2" >/dev/null ;; *) return 1 ;; esac ;;
        SONIDOS_VOLUMEN)  case "$2" in 0.2|0.35|0.5|0.75|1.0) cmd_sonidos volumen "$2" >/dev/null; source "$CONF"; sonido volumen ;; *) return 1 ;; esac ;;
        SPOTIFY_COLORES)  case "$2" in fondo|estetica) conf_set SPOTIFY_COLORES "$2" ;; *) return 1 ;; esac ;;
        COLORES_FIJOS)    case "$2" in si) cmd_colores bloquear >/dev/null ;; no) cmd_colores soltar >/dev/null ;; *) return 1 ;; esac ;;
        COLORES_INTENSIDAD|COLORES_ACENTO)
                          case "$1=$2" in COLORES_INTENSIDAD=suave|COLORES_INTENSIDAD=normal|COLORES_INTENSIDAD=viva|COLORES_INTENSIDAD=intensa|\
                                          COLORES_ACENTO=primary|COLORES_ACENTO=secondary|COLORES_ACENTO=tertiary) ;; *) return 1 ;; esac
                          conf_set "$1" "$2"; printf -v "$1" %s "$2"
                          [ "$1" = COLORES_INTENSIDAD ] && { conf_set PALETA_VIVA no; PALETA_VIVA=no; }   # replaces the old setting
                          recolorear ;;
        FONDO_MANANA|FONDO_TARDE|FONDO_NOCHE)   # folder for that part of the day ("-" = none)
                          [ "$2" = "-" ] || [ -d "$WALLS/$2" ] || return 1
                          local m t n; m="${FONDO_MANANA:--}"; t="${FONDO_TARDE:--}"; n="${FONDO_NOCHE:--}"
                          case "$1" in FONDO_MANANA) m="$2" ;; FONDO_TARDE) t="$2" ;; *) n="$2" ;; esac
                          if [ "$m$t$n" = "---" ]; then cmd_fondo horario no >/dev/null; else cmd_fondo horario "$m" "$t" "$n" >/dev/null; fi ;;
        FONDOS_SOLO_FAVORITOS) case "$2" in si|no) conf_set FONDOS_SOLO_FAVORITOS "$2" ;; *) return 1 ;; esac ;;
        PERFIL_EXTERNA|PERFIL_PORTATIL|PERFIL_DIA|PERFIL_NOCHE)   # automatic profiles (display or time of day; "-" = none)
                          local pv="$2"; [ "$pv" = "-" ] && pv=""
                          [ -z "$pv" ] || [ -d "$CFG/irokai/perfiles/$pv" ] || return 1
                          grep -q "^$1=" "$CONF" || echo "$1=" >> "$CONF"; conf_set "$1" "$pv"; rm -f "$STATE/.perfil-auto" "$STATE/.perfil-hora"
                          printf -v "$1" %s "$pv"; temporizador_fondo ;;
        TERMINAL_LEGIBLE) case "$2" in si|no) conf_set TERMINAL_LEGIBLE "$2"; TERMINAL_LEGIBLE="$2"; rm -f "$STATE/.kitty.firma" "$STATE/.rapido-ultimo"
                                       colores_rapidos "$(imagen_actual)" >/dev/null; kitty_colores ;; *) return 1 ;; esac ;;
        APP_RAPIDA)       [[ "$2" =~ ^[A-Za-z0-9._+@-]+$ ]] && { [ "$2" = auto ] || ruta_desktop "$2" >/dev/null; } || return 1; conf_set APP_RAPIDA "$2" ;;
        BLOQUEO_VACIO)    case "$2" in si|no) conf_set BLOQUEO_VACIO "$2" ;; *) return 1 ;; esac ;;
        WIDGETS_SIEMPRE)  case "$2" in si) touch "$STATE/.widgets-siempre" ;; no) rm -f "$STATE/.widgets-siempre" ;; *) return 1 ;; esac
                          hyprctl eval 'IROKAI_REVISAR_WIDGETS()' >/dev/null 2>&1 ;;
        ESCALA_EXTERNA)   # same for the external monitor (auto = from its pixel density, in bin/pantallas)
                          case "$2" in auto|1|1.25|1.5|2) conf_set ESCALA_EXTERNA "$2"; SILENCIO=1 "$IROKAI_HOME/bin/pantallas" restaurar >/dev/null 2>&1 ;; *) return 1 ;; esac ;;
        ESCALA_PORTATIL)  # size of everything on the laptop panel (auto = Irokai's rule, in bin/pantallas)
                          case "$2" in auto|1|1.25|1.5|2) conf_set ESCALA_PORTATIL "$2"; SILENCIO=1 "$IROKAI_HOME/bin/pantallas" restaurar >/dev/null 2>&1 ;; *) return 1 ;; esac ;;
        RATON_VELOCIDAD)  cmd_raton velocidad "$2" >/dev/null || return 1 ;;
        RATON_ACELERACION) cmd_raton aceleracion "$2" >/dev/null || return 1 ;;
        RATON_NATURAL)    cmd_raton natural "$2" >/dev/null || return 1 ;;
        RATON_TOQUE)      cmd_raton toque "$2" >/dev/null || return 1 ;;
        BATERIA_LIMITE)   cmd_bateria limite "$2" >/dev/null; [ $? -ne 1 ] || return 1 ;;      # (2 = saved but missing permission: the Centre offers to grant it)
        TECLADO)          case "$2" in sistema) cmd_teclado sistema >/dev/null ;; *) cmd_teclado "$2" >/dev/null || return 1 ;; esac ;;
        FONDO_AUTO)       case "$2" in no|15|30|60|120) cmd_fondo auto "$2" >/dev/null ;; *) return 1 ;; esac ;;
        TIEMPO_CIUDAD)    # text typed by the user: letters, spaces, commas, dots and dashes only
                          if [ "$2" = auto ]; then cmd_tiempo auto >/dev/null
                          elif [[ "$2" =~ ^[[:alpha:][:space:],.\'-]{2,60}$ ]]; then cmd_tiempo ciudad "$2" >/dev/null
                          else return 1; fi ;;
        REDUCIR_ANIM)     # minimal animations everywhere (Hyprland and panel cascades), for people who find them too much
                          # turning it off restores what you had before
                          local antes="$STATE/.reducir-antes" k v
                          case "$2" in si) if [ "${REDUCIR_ANIM:-no}" != si ] || [ ! -f "$antes" ]; then
                                              { echo "ANIMACIONES ${ANIMACIONES:-auto}"
                                                if shell_vivo; then for k in panelAnim listasCascada escritoriosMuelle dockAnim; do echo "$k $(qs_ipc ajuste obtener "$k")"; done; fi
                                              } > "$antes"; fi
                                          conf_set REDUCIR_ANIM si; cmd_animaciones minima >/dev/null
                                          # on the desktop too (Irokai Shell): panels appear without movement or cascades
                                          if shell_vivo; then qs_ipc ajuste poner panelAnim fundido >/dev/null; qs_ipc ajuste poner listasCascada false >/dev/null
                                              qs_ipc ajuste poner escritoriosMuelle false >/dev/null; qs_ipc ajuste poner dockAnim false >/dev/null; fi ;;
                                       no) conf_set REDUCIR_ANIM no
                                          if [ -f "$antes" ]; then
                                              while read -r k v; do
                                                  if [ "$k" = ANIMACIONES ]; then cmd_animaciones "${v:-auto}" >/dev/null
                                                  elif shell_vivo && [ -n "$v" ]; then qs_ipc ajuste poner "$k" "$v" >/dev/null; fi
                                              done < "$antes"; rm -f "$antes"
                                          else cmd_animaciones auto >/dev/null
                                              if shell_vivo; then qs_ipc ajuste restablecer panelAnim >/dev/null; qs_ipc ajuste restablecer listasCascada >/dev/null
                                                  qs_ipc ajuste restablecer escritoriosMuelle >/dev/null; qs_ipc ajuste restablecer dockAnim >/dev/null; fi
                                          fi ;;
                                       *) return 1 ;; esac ;;
        *) return 1 ;;
    esac
}
cmd_grabar() { # grabar [pantalla|zona|parar]: screen recording on the GPU (VA-API); run again to stop
    local pidf="$STATE/.grabando"
    if [ -f "$pidf" ] && [ "$(cat "/proc/$(cat "$pidf")/comm" 2>/dev/null)" != wf-recorder ]; then rm -f "$pidf"; fi   # recording died or the PC was rebooted
    if [ -f "$pidf" ] && kill -0 "$(cat "$pidf")" 2>/dev/null; then
        local p; p="$(cat "$pidf")"; kill -INT "$p"; rm -f "$pidf"
        qs_ipc grabacion parar >/dev/null
        local i; for i in $(seq 30); do kill -0 "$p" 2>/dev/null || break; sleep 0.1; done   # let it close the file
        aviso "Grabación guardada" "$(basename "$(cat "$STATE/.grabacion" 2>/dev/null)")" video; return 0
    fi
    [ "${1:-}" = parar ] && return 0
    tiene wf-recorder || die "Falta wf-recorder"
    local dir; dir="$(xdg-user-dir VIDEOS 2>/dev/null || echo "$HOME/Vídeos")/Grabaciones"; mkdir -p "$dir"
    local f="$dir/grabacion-$(date +%Y%m%d-%H%M%S).mp4" geo=() enc=()
    if [ "${1:-pantalla}" = zona ]; then local g; g="$(slurp 2>/dev/null)" || return 0; geo=(-g "$g")
    else   # without -o and with two displays wf-recorder asks which one and, with nobody to answer, exits: use the focused one
        local m; m="$(hyprctl monitors -j 2>/dev/null | python3 -c 'import sys,json;print(next((x["name"] for x in json.load(sys.stdin) if x.get("focused")),""))' 2>/dev/null)"
        [ -n "$m" ] && geo=(-o "$m")
    fi
    # encode on the GPU that draws the desktop (not the CPU); without VA-API, fast x264
    # qp=18: fixed quality (the default leaves animated wallpapers blocky) · -r 60: constant frame rate
    local dri; dri="$(render_escritorio)"; [ -n "$dri" ] || dri="$(ls /dev/dri/renderD* 2>/dev/null | head -1)"
    if escritorio_nvidia; then enc=(-c h264_nvenc -p cq=18 -r 60)       # NVIDIA has no VA-API: NVENC
    elif [ -n "$dri" ]; then enc=(-c h264_vaapi -d "$dri" -p qp=18 -r 60); else enc=(-c libx264 -p preset=veryfast -p crf=18 -r 60); fi
    echo "$f" > "$STATE/.grabacion"
    # desktop audio (what's playing), not the microphone
    local au; au="$(pactl get-default-sink 2>/dev/null)"; au="${au:+--audio=$au.monitor}"
    setsid wf-recorder "${geo[@]}" "${enc[@]}" ${au:+"$au"} -f "$f" </dev/null >/dev/null 2>&1 &
    echo $! > "$pidf"
    # it started if the file begins to grow; if the codec doesn't work, wf-recorder exits right away
    esperar_a 2 bash -c "[ -s \"\$1\" ] || ! kill -0 \"\$2\" 2>/dev/null" _ "$f" "$(cat "$pidf")"
    if ! kill -0 "$(cat "$pidf")" 2>/dev/null; then   # no VA-API: CPU
        setsid wf-recorder "${geo[@]}" -c libx264 -p preset=veryfast -p crf=18 -r 60 ${au:+"$au"} -f "$f" </dev/null >/dev/null 2>&1 & echo $! > "$pidf"
        sleep 0.5
    fi
    if ! kill -0 "$(cat "$pidf")" 2>/dev/null; then   # don't say "Recording" if it isn't (e.g. a region spanning two displays)
        rm -f "$pidf" "$f"; aviso "No se pudo grabar" "Prueba con una zona dentro de una sola pantalla" alert-triangle; return 1
    fi
    qs_ipc grabacion empezar >/dev/null   # the bar's "Grabar" piece shows the time
    aviso "Grabando" "Super+Alt+R otra vez para parar" player-record
}
ocr_zona() { # → text in the region you select (local OCR, no internet); empty if cancelled or there's no text
    tiene tesseract || die "Falta tesseract"
    local g; g="$(slurp 2>/dev/null)" || return 1
    # get the full list first: with pipefail, "grep -q" closes the pipe early and an installed language sometimes looked missing
    local l="" x hay; hay="$(tesseract --list-langs 2>/dev/null)"
    for x in spa eng jpn fra deu ita por; do grep -qx "$x" <<< "$hay" && l="${l:+$l+}$x"; done
    [ -n "$l" ] || { aviso "Texto de la pantalla" "Faltan los idiomas: sudo pacman -S tesseract-data-eng tesseract-data-spa" alert-triangle; return 1; }
    grim -g "$g" - | tesseract stdin stdout -l "$l" 2>/dev/null | sed -e 's/[[:space:]]*$//' -e '/^$/N;/^\n$/D'
}
cmd_texto() { # texto [traducir [lang]]: copy the text in a screen region (OCR, offline); traducir goes online
    local t
    if [ "${1:-}" = traducir ]; then
        local a="${2:-es}"; [[ "$a" =~ ^[a-z]{2,3}$ ]] || die "Uso: irokai texto traducir [es|en|ja|fr…]"
        tiene trans || { aviso "Traducir" "Falta translate-shell: sudo pacman -S translate-shell" alert-triangle; return 1; }
        t="$(ocr_zona)" || return 0
        [ -n "$t" ] || { aviso "Traducir" "No he encontrado texto en esa zona" language; return 0; }
        # translate-shell sends the text to an online translator: only the selected text, nothing else
        local tr; tr="$(printf '%s' "$t" | timeout 15 trans -b -no-autocorrect ":$a" 2>/dev/null)"
        [ -n "$tr" ] || { aviso "Traducir" "No se pudo traducir (¿sin internet?)" wifi-off; return 1; }
        printf '%s' "$tr" | wl-copy
        local f="$STATE/.traduccion.txt"; printf '%s\n\n── Traducción ──\n\n%s\n' "$t" "$tr" > "$f"
        kitty --class irokai-menu --title "Traducción (copiada)" -e less -R "$f" >/dev/null 2>&1 &
        return 0
    fi
    t="$(ocr_zona)" || return 0
    [ -n "$t" ] || { aviso "Texto de la pantalla" "No he encontrado texto en esa zona" text-scan-2; return 0; }
    printf '%s' "$t" | wl-copy
    aviso "Texto copiado" "$(printf '%s' "$t" | head -c 60 | tr '\n' ' ')" text-scan-2
}
cmd_hz() { # hz [60|75|100|120|144|165|max|menu|estado]: display refresh rate (independent of any mode)
    case "${1:-menu}" in
        estado) echo "Pantalla: $(hyprctl monitors -j | python3 -c 'import sys,json;print(", ".join(f"{m["name"]} {m["refreshRate"]:.0f} Hz" for m in json.load(sys.stdin)))') · elegido: $(cat "$STATE/.hz" 2>/dev/null || echo max)" ;;
        menu)
            local o; o=$( { hyprctl monitors -j | python3 -c '
import sys, json, re
r = set()
for m in json.load(sys.stdin):
    for x in m.get("availableModes", []):
        a = re.match(r"(\d+)x(\d+)@([\d.]+)", x)
        if a and (int(a[1]), int(a[2])) == (m["width"], m["height"]): r.add(round(float(a[3])))
for v in sorted(r): print(f"{v} Hz")'; echo "Máxima del monitor"; } | elegir "Frecuencia de la pantalla (menos Hz = menos GPU)")
            case "$o" in "Máxima"*) cmd_hz max ;; *Hz) cmd_hz "${o%% *}" ;; esac ;;
        max|[0-9]*) fijar_hz "$1"; aviso "Pantalla" "$([ "$1" = max ] && echo "Frecuencia máxima del monitor" || echo "$1 Hz")" device-desktop ;;
        *) die "Uso: irokai hz [60|120|144|max|menu|estado]" ;;
    esac
}
