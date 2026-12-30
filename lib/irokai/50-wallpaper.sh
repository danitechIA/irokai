# shellcheck shell=bash
# 色界 Irokai CLI module: Static wallpapers: pick, next/random, per screen, screen-sized copies.
# Sourced by bin/irokai (in file-name order, which is the original order: some modules set variables at load time).
# Uses the globals set up in bin/irokai: IROKAI_HOME, SHARE, CFG, USERCFG, STATE, CACHE, CONF and the settings in irokai.conf.

# ─────────────────────────────────── static wallpapers ───────────────────────────────────
FAVORITOS="$USERCFG/fondos-favoritos"; OCULTOS="$USERCFG/fondos-ocultos"   # one path per line
lista_fondos() { # lista_fondos [category]: without hidden ones (still on disk, just never picked)
    local base="$WALLS"; [ -n "$1" ] && base="$WALLS/$1"
    find -H "$base" -xtype f -regextype posix-extended -iregex "$IMG_RE" -not -path "$ANIM_DIR/*" 2>/dev/null | sort \
        | if [ -s "$OCULTOS" ]; then grep -vxF -f "$OCULTOS"; else cat; fi
}
lista_aleatorio() { # like lista_fondos, but with FONDOS_SOLO_FAVORITOS=si and some favourites: only those
    if [ "${FONDOS_SOLO_FAVORITOS:-no}" = si ] && [ -s "$FAVORITOS" ]; then
        local l; l="$(lista_fondos "$1" | grep -xF -f "$FAVORITOS")"; [ -n "$l" ] && { echo "$l"; return; }
    fi
    lista_fondos "$1"
}
ruta_fondo() { # absolute path of a wallpaper, always as the lists show it: under $WALLS even if that folder (or the file) is a
    # symlink. Mixing both forms, "next" always went back to the first one and the screen-sized copy was never used
    local f r; f="$(realpath -s -- "$1" 2>/dev/null)" || return 1
    [[ "$f" == "$WALLS/"* ]] && { echo "$f"; return; }
    f="$(readlink -f -- "$f")"; r="$(readlink -f -- "$WALLS")"
    [ -n "$r" ] && [[ "$f" == "$r/"* ]] && f="$WALLS/${f#"$r"/}"
    echo "$f"
}
copiar_fondo() { # copiar_fondo <file> <folder> → where it ended up. Same name but another picture: gets a number, nothing is overwritten
    local n="${1##*/}" b e d i=2; b="${n%.*}"; e="${n##*.}"; d="$2/$n"
    while [ -e "$d" ] && ! cmp -s -- "$1" "$d"; do d="$2/$b-$i.$e"; i=$((i + 1)); done
    [ -e "$d" ] || cp -- "$1" "$d" || return 1
    echo "$d"
}
marcar_fondo() { # marcar_fondo <list> <file> si|no|cambiar → "si" or "no" (the resulting state)
    local l="$1" f; f="$(readlink -f "$2" 2>/dev/null)"; [ -f "$f" ] || die "No existe: $2"
    mkdir -p "${l%/*}"; touch "$l"
    local v; v="$(ruta_fondo "$2")"   # symlinks: the lists compare by the folder path, so both are stored
    local esta=no; { grep -qxF "$f" "$l" || grep -qxF "$v" "$l"; } && esta=si
    local quiero="$3"; [ "$quiero" = cambiar ] && { [ "$esta" = si ] && quiero=no || quiero=si; }
    if [ "$quiero" = si ] && [ "$esta" = no ]; then echo "$f" >> "$l"; [ "$v" = "$f" ] || echo "$v" >> "$l"
    elif [ "$quiero" = no ] && [ "$esta" = si ]; then grep -vxF -e "$f" -e "$v" "$l" > "$l.tmp"; mv -f "$l.tmp" "$l"; fi
    echo "$quiero"
}
# ── wallpapers scaled to the screen (share/pantalla.py): the desktop shows the copy, Irokai reasons about the original
PANT="$CACHE/pantalla"
tam_pantalla() { # width height of the largest monitor (in real pixels)
    local t; t="$(cat "$STATE/.pantalla-tam" 2>/dev/null)"
    if [ -z "$t" ]; then
        t="$(monitores_json | python3 -c "import sys,json;m=json.load(sys.stdin);m=max(m,key=lambda x:x['width']*x['height']) if m else None;print(m['width'],m['height']) if m else None" 2>/dev/null)"
        # only store what Hyprland reported: a stored fallback stuck forever and blurred wallpapers on 1440p/4K
        [ -n "$t" ] && echo "$t" > "$STATE/.pantalla-tam"
    fi
    echo "${t:-1920 1080}"
}
a_pantalla() { # original path → screen-sized copy (made on the fly if missing)
    local f="$1" r="${1#"$WALLS"/}"
    [ "$r" != "$f" ] || { echo "$f"; return; }
    [ -e "$PANT/$r" ] || python3 "$SHARE/pantalla.py" "$WALLS" "$PANT" $(tam_pantalla) "$f" 2>/dev/null
    [ -e "$PANT/$r" ] && echo "$PANT/$r" || echo "$f"
}
a_original() { local r="${1#"$PANT"/}"; [ "$r" != "$1" ] && echo "$WALLS/$r" || echo "$1"; }
sincronizar_pantalla() { # every copy and thumbnail (in the background, low priority)
    fotogramas_que_faltan
    nice -n 15 ionice -c3 python3 "$SHARE/pantalla.py" "$WALLS" "$PANT" $(tam_pantalla) 2>/dev/null
    nice -n 15 ionice -c3 python3 "$SHARE/pantalla.py" "$WALLS" "$CACHE/miniaturas" 480 270 --miniaturas 2>/dev/null
    # picker colours (Super + hold N), ready before it's opened the first time (otherwise it came up empty)
    local l; l="$(mktemp)"; python3 "$SHARE/fondos_lista.py" "$WALLS" "$CACHE/miniaturas" "" > "$l" 2>/dev/null
    # (only the filter colours now: the "cards" belonged to Noctalia's picker, Irokai Shell draws its own, and
    # they took ~160 MB, regenerated on every sync)
    nice -n 19 ionice -c3 python3 "$SHARE/colores_fondos.py" "$l" >/dev/null 2>&1
    rm -f "$l"
}

renovar_originales() { # once per computer: Irokai's wallpapers from before 3.2 become the new ones, under the same name (favourites,
    # desktops and hidden ones keep pointing at them). generar.py says which it swapped; anything yours stays as it is
    [ "$(cat "$STATE/fondos-originales" 2>/dev/null)" != 2 ] || return 0
    local l r; l="$(nice -n 15 python3 "$SHARE/originales/generar.py" "$WALLS" --renovar 2>/dev/null)" || return 0     # tried again at the next update
    echo 2 > "$STATE/fondos-originales"
    [ -n "$l" ] || return 0
    while IFS= read -r r; do rm -f "${PANT:?}/$r" "${CACHE:?}/miniaturas/$r.jpg" "$(ruta_fotograma "$WALLS/$r")"; done <<< "$l"
    repintar_fondos "$l"
    sincronizar_pantalla
}
repintar_fondos() { # repintar_fondos <list of paths under $WALLS>: shows again the ones on a screen whose file has changed
    local l="$1" v r; v="$(cat "$STATE/animado" 2>/dev/null)"
    if [ -n "$v" ]; then
        while IFS= read -r r; do [ "$(readlink -f "$WALLS/$r")" != "$v" ] || { ( poner_animado "$v" ) >/dev/null 2>&1; return; }; done <<< "$l"
        return 0
    fi
    shell_vivo || return 0                          # (at the next login the new file is read anyway)
    local todas="" resto=() m f
    while IFS=$'\t' read -r m f; do
        [ -n "$f" ] || continue; f="$(a_original "$f")"
        if [ "$m" = "*" ]; then ! grep -qxF -- "${f#"$WALLS"/}" <<< "$l" || todas="$f"
        elif [ -n "$todas" ] || grep -qxF -- "${f#"$WALLS"/}" <<< "$l"; then resto+=("$m" "$f"); fi
    done < <(python3 -c 'import json, sys
j = json.load(open(sys.argv[1])); print("*", j.get("todas") or "", sep="\t")
for m, f in (j.get("pantallas") or {}).items(): print(m, f, sep="\t")' "$STATE/fondo-pantallas.json" 2>/dev/null)
    # the shell only reads a picture again when its path changes: first the original, then the copy for the screen
    if [ -n "$todas" ]; then
        # the look you have stays, even if it isn't this folder's own
        [ "${ESTETICA_AUTO:-}" != si ] || [ ! -s "$STATE/estilo" ] || cp "$STATE/estilo" "$STATE/estilo-forzado"
        wallpaper_set "$todas" >/dev/null; sleep 1; wallpaper_set "$(a_pantalla "$todas")" >/dev/null; sleep 1
    fi
    set -- "${resto[@]}"
    while [ $# -ge 2 ]; do wallpaper_set "$2" "$1" >/dev/null; sleep 1; wallpaper_set "$(a_pantalla "$2")" "$1" >/dev/null; sleep 0.5; shift 2; done
}

temporizador_fondo() { # irokai-horario.timer only runs if something needs it: automatic wallpapers, colours or profiles
    # (without systemd's user session —Void, Artix, Alpine…— the desktop itself calls "_horario": .horario-shell, read by Irokai.qml)
    local propio=no
    if [ "${FONDO_AUTO:-no}" != no ] || [ "${COLORES_ROTAR_CADA:-no}" != no ] || [ -n "${FONDO_MANANA:-}${FONDO_TARDE:-}${FONDO_NOCHE:-}${PERFIL_DIA:-}${PERFIL_NOCHE:-}" ]; then
        mkdir -p "$CFG/systemd/user"; cp "$SHARE/systemd/irokai-horario.timer" "$SHARE/systemd/irokai-horario.service" "$CFG/systemd/user/"
        systemctl --user daemon-reload 2>/dev/null; systemctl --user enable --now irokai-horario.timer >/dev/null 2>&1 || propio=si
    else systemctl --user disable --now irokai-horario.timer >/dev/null 2>&1; fi
    echo "$propio" > "$STATE/.horario-shell"
    return 0
}
auto_fondo() { # every FONDO_AUTO minutes, a random one (favourites if asked; never hidden ones). Called by the timer
    [ "${FONDO_AUTO:-no}" = no ] && return 0
    [ "$(cat "$STATE/modo" 2>/dev/null || echo normal)" = juego ] && return 0
    local ult; ult="$(cat "$STATE/.auto-ultimo" 2>/dev/null || echo 0)"
    [ $(( ${IROKAI_AHORA:-$(date +%s)} - ult )) -ge $(( FONDO_AUTO * 60 - 60 )) ] || return 0   # (1 min of slack for the timer)
    echo "${IROKAI_AHORA:-$(date +%s)}" > "$STATE/.auto-ultimo"
    [ -f "$STATE/animado" ] && return 0                                        # leave an animated wallpaper alone
    local cat=""; [ "${FONDO_AUTO_CARPETA:-}" ] && cat="$FONDO_AUTO_CARPETA"
    local f; f="$(lista_aleatorio "$cat" | grep -vxF "$(cat "$STATE/fondo" 2>/dev/null)" | shuf -n1)"; [ -n "$f" ] && poner_fondo "$f"
}
tramo_del_dia() { local h; h=$((10#${IROKAI_HORA:-$(date +%H)})); if [ "$h" -ge 7 ] && [ "$h" -lt 14 ]; then echo manana; elif [ "$h" -ge 14 ] && [ "$h" -lt 20 ]; then echo tarde; else echo noche; fi; }
horario_fondo() { # when the part of the day changes, a wallpaper from its folder (if set). Called by irokai-horario.timer every 15 min
    local t c; t="$(tramo_del_dia)"
    [ "$(cat "$STATE/.tramo" 2>/dev/null)" = "$t" ] && return 0
    case "$t" in manana) c="${FONDO_MANANA:-}" ;; tarde) c="${FONDO_TARDE:-}" ;; *) c="${FONDO_NOCHE:-}" ;; esac
    echo "$t" > "$STATE/.tramo"
    [ -n "$c" ] && [ -d "$WALLS/$c" ] || return 0
    [ "$(cat "$STATE/modo" 2>/dev/null || echo normal)" = juego ] && { rm -f "$STATE/.tramo"; return 0; }   # in a game: later
    local f; f="$(lista_aleatorio "$c" | shuf -n1)"; [ -n "$f" ] && poner_fondo "$f"
}
perfil_por_hora() { # profiles by time of day: PERFIL_DIA from 7:00 to 20:00, PERFIL_NOCHE otherwise (irokai.conf). Called by the timer
    local t n; t="$(tramo_del_dia)"; [ "$t" = noche ] || t=dia   # (morning and afternoon count as "day")
    [ "$t" = noche ] && n="${PERFIL_NOCHE:-}" || n="${PERFIL_DIA:-}"
    [ -n "$n" ] && [ -d "$CFG/irokai/perfiles/$n" ] || return 0
    [ "$(cat "$STATE/.perfil-hora" 2>/dev/null)" = "$t:$n" ] && return 0   # already applied for this part of the day
    [ "$(cat "$STATE/modo" 2>/dev/null || echo normal)" = juego ] && return 0   # in a game: later
    echo "$t:$n" > "$STATE/.perfil-hora"
    cmd_perfil poner "$n" >/dev/null 2>&1
    aviso "Escritorio «$n»" "$([ "$t" = noche ] && echo "Buenas noches" || echo "Buenos días")" "$([ "$t" = noche ] && echo moon || echo sun)"
}
categoria_de() { local r="${1#"$WALLS"/}"; [ "$r" != "$1" ] && [[ "$r" == */* ]] && echo "${r%%/*}"; }

# Stops the animated wallpaper. In game/power-saving mode mpvpaper is frozen (SIGSTOP), and a frozen process
# doesn't handle SIGTERM until it's woken up: without the CONT the paused video stayed on top of the new wallpaper.
parar_mpvpaper() { pkill -x mpvpaper 2>/dev/null; pkill -CONT -x mpvpaper 2>/dev/null
    # mpvpaper sometimes ignores SIGTERM; after 1 s, kill it
    local i; for i in 1 2 3 4 5 6 7 8 9 10; do pgrep -x mpvpaper >/dev/null || return 0; sleep 0.1; done
    pkill -KILL -x mpvpaper 2>/dev/null; return 0; }
foto_hecha() { # with "colours follow the wallpaper's animation" the shell takes a picture of the screen first: nothing may change colour before it
    local i; for i in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15; do [ "$(qs_ipc fondo foto)" = no ] || return 0; sleep 0.01; done; }
colores_tras_foto() { # colores_tras_foto <image>: recolour everything behind that picture, then say so: the effect starts with every colour in place
    foto_hecha; colores_rapidos "$1"; qs_ipc fondo coloreado >/dev/null; }
poner_fondo() { # poner_fondo <file> [forced look]
    local f; f="$(ruta_fondo "$1")"; [ -f "$f" ] || die "No existe: $1"
    parar_mpvpaper; rm -f "$STATE/animado"
    echo "$f" > "$STATE/fondo"
    [ -n "$2" ] && echo "$2" > "$STATE/estilo-forzado"
    local antes; antes="$(wallpaper_get)"
    local fp; fp="$(a_pantalla "$f")"            # the screen-sized copy (much lighter)
    # colours in parallel with the wallpaper change, without waiting for the hook
    echo "$fp" > "$STATE/.rapido-ultimo"
    wallpaper_set "$fp" >/dev/null
    ( colores_tras_foto "$fp" ) 8>&- 9>&- &
    # The desktop fires the "wallpaper_changed" hook → irokai _gancho-fondo applies the look.
    # If the wallpaper didn't actually change, the hook doesn't fire, so apply it here.
    if [ "$antes" = "$fp" ]; then gancho_fondo "$fp"; fi
}

fondo_reciente() { # the last 40 wallpapers that stayed, newest first (picker → "Recientes"); an animated one counts as its video
    local f="$1" l="$STATE/fondos-recientes" t
    [[ "$f" == "$STATE/fotogramas/"* ]] && f="$(cat "$STATE/animado" 2>/dev/null)"
    [ -n "$f" ] && [[ "$f" != *$'\n'* ]] || return 0
    t="$(mktemp "$l.XXXXXX")" || return 0
    { printf '%s\n' "$f"; grep -vxF -e "$f" "$l" 2>/dev/null | head -39; } > "$t"; mv -f "$t" "$l"
}
gancho_fondo() { # called every time the wallpaper changes (from any panel)
    local f="${1:-$NOCTALIA_WALLPAPER_PATH}"; [ -n "$f" ] || f="$(wallpaper_get)"
    [ -n "$f" ] || return
    [ -f "$f" ] || return 0   # a wallpaper that doesn't exist isn't recorded and doesn't change colours
    # "fondo en <monitor>": a wallpaper for one other monitor doesn't change the global colours or look
    if [ "$(cat "$STATE/.fondo-otra-pantalla" 2>/dev/null)" = "$f" ] && \
       [ $(( $(date +%s) - $(stat -c %Y "$STATE/.fondo-otra-pantalla" 2>/dev/null || echo 0) )) -le 5 ]; then
        rm -f "$STATE/.fondo-otra-pantalla"; return 0; fi   # (the marker expires: if the hook never came, the next change isn't skipped)
    # Colours right away, in step with the UI (no waiting)
    # (skipped if poner_fondo already started it for this same wallpaper a moment ago)
    if [[ "$f" != "$STATE/fotogramas/"* ]] && ! { [ "$(cat "$STATE/.rapido-ultimo" 2>/dev/null)" = "$f" ] && \
         [ $(( $(date +%s) - $(stat -c %Y "$STATE/.rapido-ultimo" 2>/dev/null || echo 0) )) -le 2 ]; }; then
        ( colores_rapidos "$f" ) 8>&- 9>&- &
    fi
    # Fast changes (or several monitors) mean a burst of hook calls. Applying the look for each one
    # ran magick + python + a Hyprland reload every time and pinned the CPU, so wait a little
    # and let only the LAST call apply the look (debounce).
    local turno="$$.$RANDOM"; echo "$turno" > "$STATE/.gancho.turno"
    sleep "${IROKAI_ESPERA_FONDO:-0.8}"
    [ "$(cat "$STATE/.gancho.turno" 2>/dev/null)" = "$turno" ] || return 0
    # fd 8, since fd 9 is the command's main lock and reusing it released that one halfway. Waits 20 s at most
    exec 8>"$STATE/.gancho.lock"; flock -w 20 8 || return 0   # if another change is being applied, wait instead of dropping this one
    [ "$(cat "$STATE/.gancho.turno" 2>/dev/null)" = "$turno" ] || return 0
    f="$(a_original "$f")"                       # screen-sized copy → the original wallpaper
    echo "$f" > "$STATE/ultimo-gancho"
    fondo_reciente "$f"
    local e=""
    local actual; actual="$(cat "$STATE/estilo" 2>/dev/null)"
    if [ -f "$STATE/estilo-forzado" ]; then e="$(cat "$STATE/estilo-forzado")"; rm -f "$STATE/estilo-forzado"
    elif [ -n "$actual" ] && ( cargar_estilo "$actual" 2>/dev/null && [ "${FIJA:-}" = si ] ); then
        e="$actual"   # fixed look (classic themes): stays even when the wallpaper changes
        [[ "$f" == "$STATE/"* ]] || echo "$f" > "$STATE/fondo"
    elif [ "$ESTETICA_AUTO" = si ]; then
        if [[ "$f" == "$STATE/fotogramas/"* ]]; then e=animados
        else
            [[ "$f" == "$STATE/"* ]] || echo "$f" > "$STATE/fondo"
            local cat; cat="$(categoria_de "$f")"; [ -n "$cat" ] && e="$(estilo_de_carpeta "$cat")"
            # new wallpaper in a folder without a look (or loose): Irokai picks one from its colours
            [ -z "$e" ] && e="$(estetica_auto_de "$f")"
        fi
    fi
    [ -z "$e" ] && [ "$PALETA_POR_FONDO" = si ] && e="$(cat "$STATE/estilo" 2>/dev/null)"
    [ -n "$e" ] && IROKAI_DESDE_FONDO=1 aplicar_estilo "$e"
    ( sleep 2; sincronizar_inicio_sesion ) 8>&- 9>&- &   # login screen to match (if enabled)
}

cmd_fondo() {
    local cur; cur="$(cat "$STATE/fondo" 2>/dev/null)"; [ -z "$cur" ] || cur="$(ruta_fondo "$cur")"
    case "${1:-}" in
        ""|elegir)
            local f; f=$(lista_fondos "$2" | sed "s|^$WALLS/||" \
                | elegir "Fondo (Enter para poner)" "'$IROKAI_HOME/bin/irokai' _preview '$WALLS/{}'")
            [ -n "$f" ] && poner_fondo "$WALLS/$f" ;;
        aleatorio) # pick a different one from the current (with few wallpapers it kept repeating and looked like it did nothing)
                   local f l; l="$(lista_aleatorio "$2")"
                   f="$(printf '%s\n' "$l" | grep . | grep -vxF -- "${cur:-/}" | shuf -n1)"
                   [ -n "$f" ] || f="$(printf '%s\n' "$l" | shuf -n1)"      # (if there's only one, that one)
                   [ -n "$f" ] && poner_fondo "$f" ;;
        generar)   # generar [degradado|aurora|kanji|noche|ondas|bokeh|azar]: an original wallpaper in your colours, sized to your screen
                   local est="${2:-azar}" d="$WALLS/irokai-generados" f tam ancho alto
                   [ "$est" = azar ] && est="$(printf '%s\n' degradado aurora kanji noche ondas bokeh | shuf -n1)"
                   case "$est" in degradado|aurora|kanji|noche|ondas|bokeh) ;; *) die "Estilos: degradado, aurora, kanji, noche, ondas, bokeh (o azar)" ;; esac
                   tam="$(monitores_json | python3 -c 'import json,sys;m=json.load(sys.stdin);m=[x for x in m if x.get("focused")] or m;print(m[0]["width"],m[0]["height"])' 2>/dev/null)"
                   read -r ancho alto <<< "${tam:-1920 1080}"
                   mkdir -p "$d"; f="$d/$est-$(date +%Y%m%d-%H%M%S).png"
                   python3 "$SHARE/fondo_generar.py" "$CACHE/paleta-rapida.json" "$f" "$est" "$ancho" "$alto" "$(kanji_de "$(cat "$STATE/estilo" 2>/dev/null)")" >/dev/null \
                       || die "No se pudo generar el fondo (¿falta imagemagick?)"
                   # thumbnail right away (without it the picker decoded the full original every time it opened)
                   python3 "$SHARE/pantalla.py" "$WALLS" "$CACHE/miniaturas" 480 270 --miniaturas "$f" 2>/dev/null
                   echo "  ${c_g}✔${c_r} $f"; poner_fondo "$f" ;;
        favorito|fav)   # fondo favorito [file] [si|no]: no file means the current one; no si/no toggles it
            local f="${2:-$cur}" r; r="$(marcar_fondo "$FAVORITOS" "$f" "${3:-cambiar}")" || exit 1
            [ "$r" = si ] && di "  ♥ " "Favorito: $(basename "$f")" || di "  ♡ " "Ya no es favorito: $(basename "$f")" ;;
        favoritos)      # fondo favoritos [solo si|no]: list them, or limit random/automatic changes to favourites
            if [ "${2:-}" = solo ]; then
                case "$3" in si|no) conf_set FONDOS_SOLO_FAVORITOS "$3"; di "" "Aleatorio solo entre favoritos: $3" ;; *) die "Uso: irokai fondo favoritos solo si|no" ;; esac
            else cat "$FAVORITOS" 2>/dev/null; fi ;;
        ocultar)        # fondo ocultar [file]: never shown again (not deleted); if it's the current one, move to the next
            local f="${2:-$cur}"; marcar_fondo "$OCULTOS" "$f" si >/dev/null
            hecho "Oculto: $(basename "$f") (vuelve con: irokai fondo mostrar)"
            [ "$(ruta_fondo "$f")" = "$cur" ] && [ -z "${IROKAI_NO_SALTAR:-}" ] && { local n; n="$(lista_aleatorio | shuf -n1)"; [ -n "$n" ] && poner_fondo "$n"; }
            return 0 ;;
        mostrar)        # fondo mostrar <file>|todos
            if [ "${2:-}" = todos ]; then rm -f "$OCULTOS"; hecho "Todos los fondos vuelven a salir"
            else [ -n "${2:-}" ] || die "Uso: irokai fondo mostrar <archivo>|todos"; marcar_fondo "$OCULTOS" "$2" no >/dev/null; hecho "Vuelve a salir: $(basename "$2")"; fi ;;
        ocultos) cat "$OCULTOS" 2>/dev/null ;;
        en|pantalla)   # fondo en <monitor> <file>: only on that monitor (e.g. HDMI-A-1); colours keep following the primary one
            local mon="${2:-}" f; f="$(ruta_fondo "${3:-}")"
            local ms; ms="$(monitores_json)"
            python3 -c 'import sys,json; sys.exit(0 if sys.argv[1] in [m["name"] for m in json.load(sys.stdin)] else 1)' "$mon" <<< "$ms" \
                || die "Uso: irokai fondo en <pantalla> <archivo>. Pantallas: $(python3 -c 'import sys,json;print(" ".join(m["name"] for m in json.load(sys.stdin)))' <<< "$ms")"
            [ -f "$f" ] || die "No existe: ${3:-}"
            [[ "${f,,}" =~ \.(jpe?g|png|webp|gif|bmp|avif|jxl)$ ]] || die "«$(basename "$f")» no es una imagen (vale: jpg, png, webp, gif…)"
            local fp; fp="$(a_pantalla "$f")"
            echo "$fp" > "$STATE/.fondo-otra-pantalla"   # the wallpaper hook leaves colours and look alone for this one
            wallpaper_set "$fp" "$mon" >/dev/null || die "El escritorio no pudo ponerlo (¿está en marcha?)"
            echo "  ✔ $(basename "$f") en $mon" ;;
        horario)   # fondo horario <morning> <afternoon> <night> | no | estado: a folder for each part of the day
            case "${2:-estado}" in
                estado) di "" "Mañana (7-14 h): ${FONDO_MANANA:-—} · Tarde (14-20 h): ${FONDO_TARDE:-—} · Noche: ${FONDO_NOCHE:-—}" ;;
                no) conf_set FONDO_MANANA ""; conf_set FONDO_TARDE ""; conf_set FONDO_NOCHE ""; FONDO_MANANA=""; FONDO_TARDE=""; FONDO_NOCHE=""
                    temporizador_fondo; rm -f "$STATE/.tramo"; di "" "Fondo según la hora: apagado" ;;
                *)  local x; for x in "$2" "${3:-}" "${4:-}"; do [ -z "$x" ] || [ "$x" = "-" ] || [ -d "$WALLS/$x" ] || die "No existe la carpeta de fondos «$x». Mira: irokai fondo categorias"; done
                    conf_set FONDO_MANANA "${2/#-/}"; conf_set FONDO_TARDE "${3/#-/}"; conf_set FONDO_NOCHE "${4/#-/}"
                    source "$CONF"; temporizador_fondo
                    rm -f "$STATE/.tramo"; horario_fondo; di "" "Fondo según la hora: encendido" ;;
            esac ;;
        siguiente|anterior)
            local cat; cat="$(categoria_de "$cur")"
            mapfile -t L < <(lista_fondos "$cat"); [ ${#L[@]} -gt 0 ] || die "No hay fondos"
            local i=0 k paso=1; [ "$1" = anterior ] && paso=-1
            for k in "${!L[@]}"; do [ "${L[$k]}" = "$cur" ] && i=$(( (k + paso + ${#L[@]}) % ${#L[@]} )); done
            poner_fondo "${L[$i]}" ;;
        carpeta-siguiente|carpeta-anterior)   # Super+Shift+N: next folder (anime → lofi → …), a random wallpaper from it
            local cat; [ -f "$STATE/animado" ] && cat=animados || cat="$(categoria_de "$cur")"
            local C=() d; for d in "$WALLS"/*/; do d="${d%/}"; d="${d##*/}"
                { [ "$d" = animados ] && [ -n "$(lista_animados | head -1)" ]; } || [ -n "$(lista_fondos "$d" | head -1)" ] && C+=("$d"); done
            [ ${#C[@]} -gt 0 ] || die "No hay carpetas con fondos"
            local i=0 k paso=1; [ "$1" = carpeta-anterior ] && paso=-1
            for k in "${!C[@]}"; do [ "${C[$k]}" = "$cat" ] && i=$(( (k + paso + ${#C[@]}) % ${#C[@]} )); done
            if [ "${C[$i]}" = animados ]; then cmd_animado aleatorio
            else poner_fondo "$(lista_fondos "${C[$i]}" | shuf -n1)"; aviso "Carpeta" "${C[$i]}" folder-pictures; fi ;;
        categorias)
            for d in "$WALLS"/*/; do
                [ -d "$d" ] || die "No hay carpetas con fondos"
                local n; n=$(basename "$d"); local c; c=$(find "$d" -maxdepth 1 -type f | wc -l)
                local e; e=$(estilo_de_carpeta "$n"); printf "  %-18s %4s  ${c_d}%s${c_r}\n" "$n" "$c" "${e:+→ estética $e}"
            done ;;
        actual) echo "${cur:-?}"; [ -f "$STATE/animado" ] && echo "animado: $(cat "$STATE/animado")"; return 0 ;;
        abrir)  mkdir -p "$WALLS"; xdg-open "$WALLS" >/dev/null 2>&1 & ;;   # (doesn't exist yet on a fresh install)
        añadir|anadir|nuevo)   # fondo añadir <file|folder|URL> [target folder]
            local src="$2" dest="$WALLS/${3:-mios}" ultimo=""; [ -n "$src" ] || die "Uso: fondo añadir <imagen, carpeta o enlace> [carpeta]"
            mkdir -p "$dest"
            if [[ "$src" =~ ^https?:// ]]; then
                local e; e="$(mktemp)"; ultimo="$(python3 -I "$SHARE/bajar_fondo.py" "$dest" "$src" 2> "$e")" \
                    || { local m; m="$(tail -1 "$e")"; rm -f "$e"; die "No se pudo descargar: $m"; }
                rm -f "$e"
            elif [ -d "$src" ]; then
                local n=0 f; while IFS= read -r f; do ultimo="$(copiar_fondo "$f" "$dest")" || die "No se pudo guardar"; n=$((n+1)); done \
                    < <(find -H "$src" -maxdepth 1 -xtype f -regextype posix-extended -iregex "$IMG_RE")
                [ "$n" -gt 0 ] || die "En esa carpeta no hay imágenes: $src"
                hecho "$n fondos añadidos a $dest"
            elif [ -f "$src" ]; then
                [[ "${src,,}" =~ \.(jpe?g|png|webp|bmp|gif|mp4|webm|mkv|mov)$ ]] || die "«$(basename "$src")» no es una imagen (vale: jpg, png, webp, gif…)"
                ultimo="$(copiar_fondo "$src" "$dest")" || die "No se pudo guardar"
            else die "No existe: $src"; fi
            if [ -n "$ultimo" ] && [ -f "$ultimo" ]; then
                if [[ "${ultimo,,}" =~ \.(mp4|webm|mkv|mov|gif)$ ]] && [[ ! "$ultimo" =~ ^"$ANIM_DIR" ]]; then
                    mkdir -p "$ANIM_DIR"; local a; a="$(copiar_fondo "$ultimo" "$ANIM_DIR")" || die "No se pudo guardar"; rm -f -- "$ultimo"; ultimo="$a"; poner_animado "$ultimo"
                else poner_fondo "$ultimo"; fi
                ( sincronizar_pantalla ) 8>&- 9>&- &
                sleep 2; hecho "Puesto: $(basename "$ultimo") · estética automática: $(cat "$STATE/estilo" 2>/dev/null)"
            fi ;;
        auto)   # automatic change every X minutes (Irokai's timer, which knows about favourites and hidden ones)
            local min="${2:-30}"
            [[ "$min" =~ ^(no|15|30|45|60|90|120|180|240)$ ]] || die "Uso: irokai fondo auto no|15|30|45|60|90|120|180|240"
            conf_set FONDO_AUTO "$min"; FONDO_AUTO="$min"; date +%s > "$STATE/.auto-ultimo"
            temporizador_fondo; di "" "Cambio automático: $min$([ "$min" = no ] || echo " min")" ;;
        *)
            if [ -f "$1" ]; then
                # images only: any other file (a .txt, say) would become the "wallpaper" and the screen went black
                [[ "${1,,}" =~ \.(jpe?g|png|webp|gif|bmp|avif|jxl)$ ]] || die "«$(basename "$1")» no es una imagen (vale: jpg, png, webp, gif…)"
                poner_fondo "$1"
            elif [ -d "$WALLS/$1" ]; then cmd_fondo aleatorio "$1"
            else die "No sé qué es «$1». Prueba: irokai fondo categorias"; fi ;;
    esac
}
