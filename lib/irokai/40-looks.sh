# shellcheck shell=bash
# 色界 Irokai CLI module: Looks ("estéticas"): colours, palettes, terminal/Spotify/apps theming.
# Sourced by bin/irokai (in file-name order, which is the original order: some modules set variables at load time).
# Uses the globals set up in bin/irokai: IROKAI_HOME, SHARE, CFG, USERCFG, STATE, CACHE, CONF and the settings in irokai.conf.

# ─────────────────────────────────── looks ───────────────────────────────────
ruta_estilo() { # looks in ~/.config/irokai/estilos (user-made) first
    local d; for d in "$USERCFG/estilos" "$SHARE/estilos"; do [ -f "$d/$1.conf" ] && { echo "$d/$1.conf"; return; }; done
    return 1
}
cargar_estilo() {
    local f="$USERCFG/estilos/$1.conf"; [ -f "$f" ] || f="$SHARE/estilos/$1.conf"; [ -f "$f" ] || return 1   # (ruta_estilo without a subshell: the lists load them all)
    unset NOMBRE DESCRIPCION CARPETA COLORES ACENTO SIMBOLO PALETA SPICETIFY LOGO COLOR_TERMINAL ANIMACION REDONDEO BORDE HUECOS PALETA_IMAGEN FIJA KANJI
    # shellcheck disable=SC1090
    source "$f"
}
lista_estilos() {
    { ls "$SHARE/estilos" "$USERCFG/estilos" 2>/dev/null; } | grep '\.conf$' | sed 's/\.conf$//' | sort -u
}
estilo_de_carpeta() { # returns the look whose FOLDER matches
    local cat="$1" e
    for e in $(lista_estilos); do ( cargar_estilo "$e" && [ "$CARPETA" = "$cat" ] ) && { echo "$e"; return; }; done
    return 1
}

imagen_actual() { # the image on screen right now (static wallpaper or a frame of the animated one)
    if [ -f "$STATE/animado" ]; then fotograma "$(cat "$STATE/animado")"; else cat "$STATE/fondo" 2>/dev/null; fi
}
# "Lock colours": the palette always comes from the image saved here, even when the wallpaper changes
FIJOS="$STATE/colores-fijos"; NOCT_FIJA="$CFG/noctalia/palettes/IrokaiFija.json"
# clean up old state: nobody picks "custom IrokaiFija/Viva" in .colores by hand, a bridge left it there; back to "from wallpaper"
if [[ "$(cat "$STATE/.colores" 2>/dev/null)" == "custom Irokai"* ]]; then
    printf 'wallpaper %s\n' "$(cat "$STATE/.esquema" 2>/dev/null | grep -v '^Irokai' || echo vibrant)" > "$STATE/.colores" 2>/dev/null
fi
colores_fijos() { local f; f="$(cat "$FIJOS" 2>/dev/null)"; [ -n "$f" ] && [ -f "$f" ] && echo "$f"; }
imagen_colores() { colores_fijos || imagen_actual; }   # where the colours come from
cmd_inicio_sesion() { # inicio-sesion activar|desactivar|estado: Irokai's login screen (greetd)
    case "${1:-estado}" in
        activar|desactivar)
            # sudo needs a password: always in a terminal window, never silently
            local o=("$SHARE/inicio-sesion/instalar.sh" "$1"); [ "$1" = activar ] && o+=("$USER" "$IROKAI_HOME")
            if [ -t 0 ]; then sudo bash "${o[@]}"; else ( abrir_terminal --clase irokai-terminal --mantener -e sudo bash "${o[@]}" ) & fi
            [ "$1" = activar ] && sincronizar_inicio_sesion ;;
        estado) if grep -q irokai-greeter-session /etc/greetd/config.toml 2>/dev/null; then di "" "Pantalla de inicio de Irokai: puesta"
                else di "" "Pantalla de inicio de Irokai: no (se pone con «irokai inicio-sesion activar»)"; fi ;;
        *) die "Uso: irokai inicio-sesion activar|desactivar|estado" ;;
    esac
}
sincronizar_inicio_sesion() { # copy your wallpaper, colours and user to the login screen (if it's enabled)
    local d=/var/lib/irokai-greeter; [ -d "$d" ] && [ -w "$d" ] || return 0
    local f; f="$(imagen_actual 2>/dev/null)"
    [ -f "$f" ] && magick "${f}[0]" -resize 1920x1080^ -quality 85 "$d/fondo.tmp.jpg" 2>/dev/null && mv -f "$d/fondo.tmp.jpg" "$d/fondo"
    [ -f "$CACHE/paleta-rapida.json" ] && cp -f "$CACHE/paleta-rapida.json" "$d/paleta.json.tmp" && mv -f "$d/paleta.json.tmp" "$d/paleta.json"
    echo "$USER" > "$d/ultimo-usuario"; chmod a+r "$d"/* 2>/dev/null
}

cmd_mosaico() { # _mosaico si|no: tiled windows (Hyprland's default) or floating ones as on Windows/macOS
    # Windows floated by this rule get the "irokai-flotante" tag, so going back to tiling only re-tiles THOSE (ones that
    # float on purpose, like the volume mixer or picture-in-picture, stay as they are). Dropping the rule alone left open
    # windows floating over the tiled ones, and a big terminal covered every new window.
    # Read them before reloading: on reload Hyprland may drop tags that came from a rule that no longer exists.
    local f="$CFG/hypr/config/irokai/mosaico.lua" v=""; mkdir -p "${f%/*}"
    case "${1:-si}" in
        no) printf '%s\n' '-- Irokai: ventanas flotantes (Ajustes rápidos → Mosaico auto apagado)' \
                           'hl.window_rule({ name = "irokai-flotantes", match = { class = ".*" }, float = true, tag = "+irokai-flotante" })' > "$f" ;;
        *)  v="$(hyprctl clients -j 2>/dev/null | python3 -c '
import json, sys
for c in json.load(sys.stdin):
    if c.get("floating") and not c.get("pinned") and any(t.rstrip("*") == "irokai-flotante" for t in c.get("tags", [])):
        print(c["address"])' 2>/dev/null)"
            printf '%s\n' '-- Irokai: ventanas en mosaico (lo normal de Hyprland)' > "$f" ;;
    esac
    hyprctl reload >/dev/null 2>&1
    local w; for w in $v; do
        hyprctl eval "hl.dispatch(hl.dsp.window.float({ action = \"disable\", window = \"address:$w\" }))" >/dev/null 2>&1
    done
}

cmd_tema() { # tema claro | oscuro | alternar: light/dark mode, stored by Irokai
    case "${1:-alternar}" in
        claro)    touch "$STATE/.claro" ;;
        oscuro)   rm -f "$STATE/.claro" ;;
        alternar) if [ -f "$STATE/.claro" ]; then rm -f "$STATE/.claro"; else touch "$STATE/.claro"; fi ;;
        estado)   [ -f "$STATE/.claro" ] && echo claro || echo oscuro; return ;;
        *) die "Uso: irokai tema claro|oscuro|alternar|estado" ;;
    esac
    # a chosen palette (built-in or yours) keeps its colours on the other side; otherwise the wallpaper's again
    # like a wallpaper change: a picture of the screen goes away with the effect, with the new colours already behind it
    qs_ipc fondo tapar >/dev/null; foto_hecha
    local esq; esq="$(paleta_elegida_esquema 2>/dev/null || cat "$STATE/.colores" 2>/dev/null)"
    if [[ "$esq" == builtin* || "$esq" == custom* ]]; then colores_esquema "$esq"; plantillas_de_paleta; else recolorear; fi
    qs_ipc fondo coloreado >/dev/null
    aviso "Tema $(cmd_tema estado)" "" "$( [ -f "$STATE/.claro" ] && echo sun || echo moon )"
}

recolorear() { # re-extract colours (after changing intensity or accent): locked ones or the wallpaper's
    if colores_fijos >/dev/null; then cmd_colores bloquear "$(colores_fijos)" >/dev/null; return; fi
    rm -f "$STATE/.rapido-ultimo"; colores_rapidos "$(imagen_actual)" >/dev/null
    local e; e="$(cat "$STATE/estilo" 2>/dev/null || echo samurai)"; aplicar_estilo "$e"
    # back to defaults: the wallpaper scheme again
    viva_activa || { local esq; esq="$(esquema_para "$COLORES")"; color_scheme_set $esq; }
}
cmd_colores() {
    case "${1:-estado}" in
        bloquear|fijar)   # colores bloquear [image]: without an image, the wallpaper on screen now
            local img; img="$(readlink -f "${2:-$(imagen_actual)}")"; [ -f "$img" ] || die "No hay imagen de la que sacar los colores"
            local esq pal="$CACHE/paleta-fija.json"; esq="$(cat "$STATE/.esquema" 2>/dev/null)"; esq="${esq:-vibrant}"
            mkdir -p "$CACHE" "${NOCT_FIJA%/*}"
            local modo=--dark; [ -f "$STATE/.claro" ] && modo=--light   # in light mode the palette has to be the light one
            palette_from_image "$img" "$esq" "$modo" "$pal" || die "No se pudieron leer los colores de la imagen"
            python3 "$SHARE/paleta_viva.py" "$pal" "$NOCT_FIJA" "$(colores_k)" --acento "${COLORES_ACENTO:-primary}" --propios "${COLORES_PROPIOS:-}" || die "No se pudo crear la paleta"
            echo "$img" > "$FIJOS"
            color_scheme_set custom IrokaiFija
            rm -f "$STATE/.rapido-ultimo"; colores_rapidos "$img" >/dev/null; aplicar_estilo "$(cat "$STATE/estilo" 2>/dev/null || echo samurai)"
            aviso "Colores bloqueados" "Se quedan aunque cambies de fondo" lock ;;
        soltar|desbloquear)
            rm -f "$FIJOS"
            rm -f "$STATE/.rapido-ultimo"; colores_rapidos "$(imagen_actual)" >/dev/null; aplicar_estilo "$(cat "$STATE/estilo" 2>/dev/null || echo samurai)"
            aviso "Colores del fondo" "Cada fondo vuelve a traer los suyos" lock-open ;;
        cambiar) if colores_fijos >/dev/null; then cmd_colores soltar; else cmd_colores bloquear; fi ;;
        estado) local f; f="$(colores_fijos)" && di "" "bloqueados: $f" || di "" "del fondo"
                di "" "intensidad: $(L "${COLORES_INTENSIDAD:-normal}") · color principal: ${COLORES_ACENTO:-primary}" ;;
        propio|rgb)   # colores propio <what> <#rrggbb|quitar>: any RGB for one palette colour (bar, widgets, panels…)
            local r="${2:-}" v="${3:-}"
            case "$r" in primario) r=primary ;; secundario) r=secondary ;; terciario) r=tertiary ;; fondo) r=surface ;;
                fondo2) r=surface_variant ;; texto) r=on_surface ;; texto2) r=on_surface_variant ;; borde) r=outline ;; esac
            [[ " primary secondary tertiary surface surface_variant on_surface on_surface_variant outline " == *" $r "* ]] \
                || die "Uso: irokai colores propio primario|secundario|terciario|fondo|fondo2|texto|texto2|borde <#rrggbb|quitar>"
            [[ "$v" =~ ^#?[0-9a-fA-F]{6}$ ]] && v="#${v#\#}"
            [[ "$v" =~ ^#[0-9a-fA-F]{6}$ || "$v" == quitar ]] || die "Color no válido: escribe un RGB en hexadecimal, por ejemplo #e53935"
            local nuevo="" par
            for par in ${COLORES_PROPIOS:-}; do [ "${par%%=*}" = "$r" ] || nuevo+="$par "; done
            [ "$v" = quitar ] || nuevo+="$r=${v,,}"
            nuevo="$(echo $nuevo)"; conf_set COLORES_PROPIOS "$nuevo"; COLORES_PROPIOS="$nuevo"
            recolorear; hecho "${2}: ${v}" ;;
        propios) di "" "${COLORES_PROPIOS:-(ninguno: todo sale del fondo)}" ;;
        propios-quitar) conf_set COLORES_PROPIOS ""; COLORES_PROPIOS=""; recolorear; hecho "Colores propios quitados: todo vuelve a salir del fondo" ;;
        intensidad) ajuste COLORES_INTENSIDAD "${2:-}" || die "Uso: irokai colores intensidad suave|normal|viva|intensa" ;;
        principal|acento) local a="${2:-}"; case "$a" in primario) a=primary ;; secundario) a=secondary ;; terciario) a=tertiary ;; esac
                ajuste COLORES_ACENTO "$a" || die "Uso: irokai colores principal primario|secundario|terciario" ;;
        *) die "Uso: irokai colores [estado | bloquear [imagen] | soltar | cambiar | intensidad <nivel> | principal <color> | propio <qué> <#rrggbb|quitar> | propios | propios-quitar]" ;;
    esac
}
paleta_de() { # paleta_de <image> → cache file with ACENTO_IMG, COLORES_IMAGEN and ESTETICA_AUTO
    local img="$1"; [ -f "$img" ] && tiene magick || return 1
    mkdir -p "$CACHE/paletas"
    local c="$CACHE/paletas/$(printf '%s' "$img" | md5sum | cut -c1-16).sh"
    { [ -s "$c" ] && [ "$c" -nt "$img" ] && grep -q ESTETICA_AUTO "$c"; } || python3 "$SHARE/paleta.py" "$img" > "$c" 2>/dev/null
    echo "$c"
}
estetica_auto_de() { # picks the base look that best fits any image
    local c ESTETICA_AUTO=""; c="$(paleta_de "$1")" && source "$c" 2>/dev/null
    ruta_estilo "${ESTETICA_AUTO:-samurai}" >/dev/null && echo "${ESTETICA_AUTO:-samurai}" || echo samurai
}

mezclar_paleta_imagen() { # sets ACENTO/PALETA from the colours of the current image
    [ "$PALETA_POR_FONDO" = si ] && [ "${PALETA_IMAGEN:-si}" != no ] || return 0
    local img c; img="$(imagen_colores)"; c="$(paleta_de "$img")" || return 0
    local MONOCROMO="" ACENTO2="" COLORES_IMAGEN="" ESTETICA_AUTO=""
    # shellcheck disable=SC1090
    source "$c" 2>/dev/null
    # black-and-white image: neutral accent instead of the look's fixed colour (e.g. the gold of «Animado»)
    [ "$MONOCROMO" = si ] && [ "${PALETA_IMAGEN:-si}" != parcial ] && { ACENTO="d4d4d4"; return 0; }
    [ -z "$COLORES_IMAGEN" ] && return 0
    local claves="samurai sakura carp crystal violet aqua fuji"
    if [ "${PALETA_IMAGEN:-si}" = parcial ]; then claves="carp crystal aqua"; else ACENTO="$ACENTO_IMG"; fi
    local par k nueva="" 
    for par in $PALETA; do
        k="${par%%=*}"
        if [[ " $claves " == *" $k "* ]] && [[ " $COLORES_IMAGEN " =~ \ $k=(#[0-9A-Fa-f]{6}) ]]; then nueva+="$k=${BASH_REMATCH[1]} "
        else nueva+="$par "; fi
    done
    PALETA="$nueva"
}

kanji_de() { # kanji for a look's seal: its KANJI setting (editable in the editor), or the default one
    local k; k="$(KANJI=; cargar_estilo "$1" 2>/dev/null; echo "$KANJI")"
    [ -n "$k" ] && [ "${#k}" -le 2 ] && { echo "$k"; return; }
    case "$1" in
        samurai) echo 侍 ;; sakura) echo 桜 ;; shonen) echo 激 ;; calma) echo 静 ;; montana) echo 山 ;; manga) echo 漫 ;;
        animados) echo 動 ;; anime) echo 夢 ;; lofi) echo 夜 ;; mecha) echo 機 ;; pixel) echo 画 ;; retro) echo 昔 ;; *) echo 色 ;;
    esac
}
bienvenida() { # bienvenida <look> [image]: fastfetch logo and colours for the current wallpaper
    # Runs once per wallpaper and look, alongside the colours (colores_rapidos); if the look then turns out to be a
    # different one, only the kanji is redone. Idle terminals redraw themselves (see irokai.fish).
    local ff="$CFG/fastfetch" img src nombre mini clave
    [ -d "$ff" ] && tiene fastfetch && tiene magick || return 0
    img="${2:-$(imagen_actual)}"; [ -f "$img" ] || return 0
    if [[ "$img" == "$STATE/fotogramas/"* ]]; then src="$(cat "$STATE/animado" 2>/dev/null)"; src="${src:-$img}"
    else img="$(a_original "$img")"; src="$img"
         mini="$CACHE/miniaturas/${img#"$WALLS"/}"; [[ "$mini" == *.jpg ]] || mini="$mini.jpg"; [ -f "$mini" ] && img="$mini"; fi   # 480 px: faster
    clave="$1|$src|$IDIOMA|$(md5sum < "$CACHE/paleta-rapida.json" 2>/dev/null | cut -c1-8)";   # the colours too: a fix to the palette redraws it
     [ "$(cat "$STATE/.bienvenida" 2>/dev/null)" = "$clave" ] && return 0
    echo "$clave" > "$STATE/.bienvenida"
    nombre="$(basename "${src%.*}" | sed -E 's/[-_]+/ /g; s/ ?(live wallpaper|wallpaper|moewalls com)//g' | cut -c1-40)"
    IROKAI_IDIOMA="$IDIOMA" nice -n 10 python3 "$SHARE/bienvenida.py" "$img" "$(kanji_de "$1")" "$(NOMBRE=; cargar_estilo "$1" 2>/dev/null; echo "${NOMBRE:-$1}")" \
        "$nombre" "$CACHE/paleta-rapida.json" "$ff" 2>/dev/null
}
esquema_para() { # esquema_para <look's COLORES> → scheme to request
    # A black-and-white image goes monochrome ("vibrant" makes up a red that isn't in the picture)
    local c="$1"; [[ "$c" == "wallpaper "* ]] || { echo "$c"; return; }
    local p MONOCROMO=""; p="$(paleta_de "$(imagen_colores)")" && source "$p" 2>/dev/null
    [ "$MONOCROMO" = si ] && echo "wallpaper m3-monochrome" || echo "$c"
}
aplicar_estilo() { # aplicar_estilo <id>: apply a look without changing the wallpaper
    local e="$1"
    cargar_estilo "$e" || die "No existe la estética «$e». Mira: irokai estilo lista"
    local antes; antes="$(cat "$STATE/estilo" 2>/dev/null)"
    echo "$e" > "$STATE/estilo"
    mezclar_paleta_imagen

    # 1. System-wide colours (bar, terminal, GTK/Qt, btop, cava, borders)
    # Only ask for another palette if the look uses a DIFFERENT one. When it's the same (the usual case:
    # they're all "wallpaper vibrant") it was already applied with the wallpaper, and asking again meant a
    # second full colour pass (~3 s more before everything matched).
    echo "${COLORES##* }" > "$STATE/.esquema"; echo "$COLORES" > "$STATE/.colores"
    # colours chosen by the user (irokai paleta) win over the look's: a look only changes shape
    local elegida; elegida="$(paleta_elegida_esquema)" && { COLORES="$elegida"; echo "$COLORES" > "$STATE/.colores"; }
    local esquema; esquema="$(esquema_para "$COLORES")"; viva_activa && [ -f "$NOCT_VIVA" ] && esquema="custom IrokaiViva"   # "Vivid colours"
    [[ "$COLORES" == wallpaper* ]] && colores_fijos >/dev/null && [ -f "$NOCT_FIJA" ] && esquema="custom IrokaiFija"   # locked colours
    if [ "$(color_scheme_get)" != "$esquema" ]; then
        color_scheme_set $esquema
        # a fixed palette doesn't go through colores_rapidos: terminal, borders and apps follow it here
        [[ "$esquema" == builtin* || ( "$esquema" == custom* && "$esquema" != *Irokai* ) ]] && plantillas_de_paleta
    fi
    # Discord is updated instantly by the irokai-vesktop.path unit (if enabled)

    # 2. Hyprland: accent, borders, rounding, gaps and animations
    escribir_ajustes_hypr

    # 3. Prompt (starship): palette and symbol
    local st="$CFG/starship.toml"
    if [ -f "$st" ]; then
        python3 - "$st" "$SIMBOLO" $PALETA <<'PY'
import sys, re
p, simbolo, pares = sys.argv[1], sys.argv[2], sys.argv[3:]
s = open(p, encoding="utf-8").read()
s = re.sub(r'^palette = ".*"$', 'palette = "irokai"', s, flags=re.M)
s = re.sub(r'\[ \S+ \]\(bold samurai\)', f'[ {simbolo} ](bold samurai)', s, count=1)
bloque = "[palettes.irokai]\n" + "".join(f'{k} = "{v}"\n' for k, v in (x.split("=", 1) for x in pares))
s = re.sub(r'\[palettes\.irokai\]\n(?:[a-z]+ = "[^"]*"\n)*', bloque, s)
if s != open(p, encoding="utf-8").read():     # whole or not at all: it's the user's prompt
    import os; r = os.path.realpath(p); t = r + ".irokai"
    open(t, "w", encoding="utf-8").write(s); os.chmod(t, os.stat(r).st_mode & 0o777); os.replace(t, r)
PY
    fi

    # 4. Terminal greeting (fastfetch): wallpaper thumbnail with the look's seal and colours.
    # In the background at low priority, so opening a terminal costs nothing extra.
    ( bienvenida "$e" ) 8>&- 9>&- &   # don't inherit the locks, or the next wallpaper change would wait for this

    # 5. Spotify (only if the user enabled the theme): right away if it's closed, otherwise next time it opens
    if [ -f "$STATE/spotify-tema-aceptado" ] && tiene spicetify && [ -n "$SPICETIFY" ]; then
        local ini="$CFG/spicetify/Themes/Sleek/color.ini"
        if [ "${SPOTIFY_COLORES:-fondo}" = fondo ] && [ -f "$ini" ]; then   # "Irokai" scheme with this wallpaper's colours
            declare -A PS; local q; for q in $PALETA; do PS[${q%%=*}]="${q#*=}"; done
            python3 "$SHARE/colores.py" spotify "$ini" "#${ACENTO:-c62828}" "${PS[carp]:-#D4A72C}" "${PS[fuji]:-#E2E2E2}" && SPICETIFY=Irokai
        fi
        echo "$SPICETIFY" > "$STATE/spicetify-pendiente"
        pgrep -x spotify >/dev/null || { ( spotify_aplicar_pendiente ) 8>&- 9>&- & }
    fi

    # 6. The guide and VS Code follow the look too (and its wallpaper, if enabled)
    escribir_tema_guia
    vscode_fondo_enlazar
    local vs="$CFG/Code/User/settings.json"
    # with the "NoctaliaTheme" theme the colours come from the wallpaper: leave them alone
    if [ -f "$vs" ] && ! grep -q '"workbench.colorTheme": "NoctaliaTheme"' "$vs"; then
        declare -A PV; local pp; for pp in $PALETA; do PV[${pp%%=*}]="${pp#*=}"; done
        python3 "$SHARE/colores.py" vscode "$vs" "#${ACENTO:-c62828}" "${PV[carp]:-#D4A72C}" "${PV[fuji]:-#E2E2E2}"
    fi

    # 7. Reload Hyprland once the new colours have been written
    # A single reload even if several requests arrive: the last one cancels the earlier ones
    local rt="$$.$RANDOM"; echo "$rt" > "$STATE/.recarga.turno"
    ( sleep 1.2; [ "$(cat "$STATE/.recarga.turno" 2>/dev/null)" = "$rt" ] && refrescar_hypr ) 8>&- 9>&- &

    sonido estilo
    local extra=""; [ "$PALETA_POR_FONDO" = si ] && [ "${PALETA_IMAGEN:-si}" != no ] && extra="$(t " · colores de este fondo")"
    # No toast when only the wallpaper changes: a notification's animation keeps the iGPU at
    # 30-60 % for ~7 s, more than the wallpaper change itself
    [ "${IROKAI_DESDE_FONDO:-}" = 1 ] && [ "$antes" = "$e" ] && return 0
    aviso "$SIMBOLO $(t "$NOMBRE")$extra" "$DESCRIPCION"
}

escribir_tema_guia() {
    local d="$IROKAI_HOME/docs/guia"; [ -d "$d" ] || return 0
    declare -A P; local par
    for par in $PALETA; do P[${par%%=*}]="${par#*=}"; done
    cat > "$d/tema.css" <<EOF
/* Generado por «irokai» con la estética activa. */
:root{ --estetica:"$SIMBOLO $NOMBRE"; --acento:#${ACENTO:-c62828}; --acento2:${P[samurai]:-#E53935};
       --oro:${P[carp]:-#D4A72C}; --azul:${P[crystal]:-#7E9CD8}; --verde:${P[spring]:-#98BB6C}; --papel:${P[fuji]:-#ECE8E1}; }
EOF
}

cmd_spotify_tema() { # matching Spotify theme: OPTIONAL, and at the user's own risk
    case "${1:-estado}" in
        activar)
            if [ "$IDIOMA" = en ]; then cat <<EOF
${c_a}⚠ Before turning on the Spotify theme, read this:${c_r}
  · Spotify is themed with ${c_b}Spicetify${c_r}, a community project (LGPL licence) that
    ${c_b}modifies the Spotify app${c_r} on your computer.
  · Spotify's terms of use do not allow modifying its app. Spotify could limit or suspend
    your account. ${c_b}The decision and the responsibility are yours${c_r}, not Irokai's.
  · It is a third-party extra: Irokai does not develop or maintain it, ${c_b}gives no warranty or support${c_r} for it
    and ${c_b}is not responsible${c_r} for faults, changes in the app or whatever happens to your account.
  · You can remove it whenever you want with: irokai spotify-tema desactivar
EOF
            else cat <<EOF
${c_a}⚠ Antes de activar el tema de Spotify, lee esto:${c_r}
  · Para vestir Spotify se usa ${c_b}Spicetify${c_r}, un proyecto de la comunidad (licencia LGPL) que
    ${c_b}modifica la aplicación de Spotify${c_r} en tu ordenador.
  · Las condiciones de uso de Spotify no permiten modificar su aplicación. Spotify podría
    limitar o suspender tu cuenta. ${c_b}La decisión y la responsabilidad son tuyas${c_r}, no de Irokai.
  · Es un extra de terceros: Irokai no lo desarrolla ni lo mantiene, ${c_b}no da garantía ni soporte${c_r} sobre él
    y ${c_b}no se hace responsable${c_r} de fallos, de cambios en la app ni de lo que pase con tu cuenta.
  · Puedes quitarlo cuando quieras con: irokai spotify-tema desactivar
EOF
            fi
            acepta || return 0
            tiene spicetify || { tiene paru && "$SHARE/aur_seguro.sh" spicetify-cli >/dev/null && paru -S --needed --noconfirm --skipreview spicetify-cli; } || die "No se pudo instalar spicetify-cli"
            mkdir -p "$CFG/spicetify/Themes/Sleek"
            for f in color.ini user.css; do
                curl -sfL --connect-timeout 10 --max-time 60 -o "$CFG/spicetify/Themes/Sleek/$f" "https://raw.githubusercontent.com/spicetify/spicetify-themes/master/Sleek/$f"
            done
            # extensions that ship with Spicetify: full-screen cover, lyrics, shortcuts and better shuffle
            local x2; for x2 in fullAppDisplay.js popupLyrics.js keyboardShortcut.js shuffle+.js; do spicetify config extensions "$x2" >/dev/null 2>&1; done
            date -Iseconds > "$STATE/spotify-tema-aceptado"
            cargar_estilo "$(cmd_estilo actual)" && echo "${SPICETIFY:-Psycho}" > "$STATE/spicetify-pendiente"
            hecho "Activado. Abre Spotify, inicia sesión una vez, ciérralo y vuelve a abrirlo: ya irá a juego." ;;
        desactivar)
            tiene spicetify && spicetify restore >/dev/null 2>&1
            rm -f "$STATE/spotify-tema-aceptado" "$STATE/spicetify-listo" "$STATE/spicetify-pendiente"
            hecho "Spotify vuelve a ser el original. (Para quitar Spicetify del todo: paru -Rns spicetify-cli)" ;;
        *) [ -f "$STATE/spotify-tema-aceptado" ] && di "" "Tema de Spotify: activado (aceptado el $(cat "$STATE/spotify-tema-aceptado"))" || di "" "Tema de Spotify: no activado (irokai spotify-tema activar)" ;;
    esac
}


spotify_preparar() { # get Spicetify ready (only if the user enabled it and Spotify has been opened once)
    [ -f "$STATE/spotify-tema-aceptado" ] || return 1
    tiene spicetify || return 1
    local sp="$HOME/.local/share/spotify-launcher/install/usr/share/spotify" prefs="$CFG/spotify/prefs"
    [ -d "$sp" ] && [ -f "$prefs" ] || return 1
    [ -d "$CFG/spicetify/Themes/Sleek" ] || return 1
    if [ ! -f "$STATE/spicetify-listo" ]; then
        spicetify config spotify_path "$sp" prefs_path "$prefs" current_theme Sleek >/dev/null 2>&1
        spicetify backup apply -n >/dev/null 2>&1 && touch "$STATE/spicetify-listo"
    fi
    [ -f "$STATE/spicetify-listo" ]
}

spotify_aplicar_pendiente() {
    local p="$STATE/spicetify-pendiente"
    [ -f "$p" ] && spotify_preparar || return 0
    spicetify config current_theme Sleek color_scheme "$(cat "$p")" >/dev/null 2>&1 \
        && spicetify apply -n >/dev/null 2>&1 && rm -f "$p"
}

# Irokai 2 (Noctalia) settings: read once by migrar_3 and «irokai widgets importar»
NOCT_AJUSTES="${XDG_STATE_HOME:-$HOME/.local/state}/noctalia/settings.toml"
# any windows visible on any monitor? (don't blank or lock the screen while it's being used). The desktop knows, on every compositor
escritorio_con_apps() { [ "$(qs_ipc sesion conVentanas 2>/dev/null)" = true ]; }
bloquear() { # called on idle: with BLOQUEO_VACIO=si it only locks if no windows are visible
    [ "$BLOQUEO_VACIO" = si ] && escritorio_con_apps && return 0   # apps open on the visible workspace
    shell_lock
}
apagar_pantalla() { # like bloquear: with BLOQUEO_VACIO=si the screen only turns off on an empty workspace,
    # so reading or leaving an app open doesn't blank it after 10 minutes. Undone with "dpms on"
    # always turn it off when the session is locked (windows are still "open" behind the lock screen)
    if ! shell_locked; then
        [ "$BLOQUEO_VACIO" = si ] && escritorio_con_apps && return 0
    fi
    dpms off
}
nombres_looks() { sed -n 's/^    \["\([a-z0-9-]*\)", *".*/\1/p' "$IROKAI_HOME/shell/nucleo/Looks.js" 2>/dev/null | tr '\n' ' '; }   # every look, in order
cmd_apariencia() { # apariencia [catalogo|preset <look>|deshacer|restablecer|set c-principal <colour>] · no args: Control Centre, Design page
    # The look belongs to the desktop (Irokai Shell). 2.x "full styles" are now looks; everything else is "irokai ajuste".
    # the names come from the desktop itself (Looks.js): a hand-written copy here had fallen 20 looks behind
    local looks l; looks="$(nombres_looks)"
    case "${1:-}" in
        "") qs_ipc panel abrir centro diseno >/dev/null ;;
        catalogo) di "" "Looks (irokai apariencia preset <look>): $looks"; di "" "Cada ajuste por separado: irokai ajuste lista" ;;
        preset) l="${2:-}"; case "$l" in grande|macos) l=muelle ;; windows) l=ventanas ;; ligero) l=minimal ;; irokai) l=kanji ;; esac
                [[ " $looks " == *" $l "* ]] || die "Looks: $looks"
                shell_vivo || die "El escritorio no está en marcha"
                [ "$(qs_ipc ajuste look "$l")" = ok ] && hecho "Look «$l» (Ctrl+Z en el Centro o «irokai apariencia deshacer» lo deshace)" || die "No se pudo poner el look «$l»" ;;
        deshacer) shell_vivo || die "El escritorio no está en marcha"; qs_ipc ajuste deshacer >/dev/null; hecho "Deshecho" ;;
        restablecer) cmd_ajuste_shell restablecer todo
             [ "${COLORES_ACENTO:-primary}" != primary ] && ajuste COLORES_ACENTO primary; return 0 ;;
        set) if [ "${2:-}" = c-principal ]; then ajuste COLORES_ACENTO "${3:-}" || die "Color principal: primary, secondary o tertiary"; return; fi
             die "En Irokai 3 cada ajuste es «irokai ajuste poner <clave> <valor>» (lista: irokai ajuste lista)" ;;
        *) die "Uso: irokai apariencia [catalogo | preset <look> | deshacer | restablecer | set c-principal <color>]" ;;
    esac
}
cmd_widgets_editar() { # Super+Shift+E: move widgets, their settings, show / hide
    local o
    o=$(printf '%s\n' "✋ Mover, añadir y quitar widgets (editor)" "⚙ Ajustes de cada widget (diseño, color, letra…)" "👁 Mostrar / ocultar todos los widgets" | menu "Widgets del escritorio")
    case "$o" in
        ✋*) widgets_edit ;;
        ⚙*) shell_panel_open centro widgets >/dev/null ;;
        👁*) "$IROKAI_HOME/bin/irokai" widgets ;;
    esac
}

cmd_estilo() {
    case "${1:-}" in
        ""|elegir)
            local e
            e=$(for x in $(lista_estilos); do (cargar_estilo "$x"; printf "%-11s ${c_b}%s %s${c_r}  ${c_d}%s${c_r}\n" "$x" "$SIMBOLO" "$NOMBRE" "$DESCRIPCION"); done \
                | elegir "Estética" | awk '{print $1}')
            [ -n "$e" ] && cmd_estilo "$e" ;;
        lista)
            for x in $(lista_estilos); do (cargar_estilo "$x"; printf "  %-11s %s %-11s ${c_d}%s${c_r}\n" "$x" "$SIMBOLO" "$NOMBRE" "$DESCRIPCION"); done ;;
        actual) cat "$STATE/estilo" 2>/dev/null || echo samurai ;;
        auto)
            case "$2" in si|on) conf_set ESTETICA_AUTO si;; no|off) conf_set ESTETICA_AUTO no;; *) die "Uso: irokai estilo auto si|no";; esac
            di "" "Estética automática por fondo: $2" ;;
        aplicar) aplicar_estilo "$2" ;;
        ver) python3 "$SHARE/estilo_editar.py" "$SHARE/estilos" "$USERCFG/estilos" ver "${2:-$(cmd_estilo actual)}" ;;
        editar|restablecer)   # estilo editar <id> <KEY> <value> · estilo restablecer <id>: visible right away if it's the active look
            local id="${2:-}"; [ -n "$id" ] || die "Uso: irokai estilo editar <estética> <CLAVE> <valor> | irokai estilo restablecer <estética>"
            if [ "$1" = editar ]; then python3 "$SHARE/estilo_editar.py" "$SHARE/estilos" "$USERCFG/estilos" poner "$id" "${3:-}" "${4:-}" || exit 1
            else python3 "$SHARE/estilo_editar.py" "$SHARE/estilos" "$USERCFG/estilos" restablecer "$id" || exit 1; fi
            [ "$(cmd_estilo actual)" = "$id" ] && aplicar_estilo "$id" >/dev/null 2>&1
            return 0 ;;
        nuevo)
            [ -n "$2" ] || die "Uso: irokai estilo nuevo <nombre>"
            [[ "$2" =~ ^[A-Za-z0-9_-]+$ ]] || die "El nombre solo puede llevar letras sin tilde, números, - y _ (por ejemplo: mi-estetica)"
            mkdir -p "$USERCFG/estilos"
            ruta_estilo "$2" >/dev/null && die "Ya existe «$2»"     # (it used to be overwritten without a word)
            local base; base="$(ruta_estilo "$(cmd_estilo actual)")"
            sed "s/^NOMBRE=.*/NOMBRE=\"$2\"/; s/^CARPETA=.*/CARPETA=\"$2\"/" "$base" > "$USERCFG/estilos/$2.conf"
            mkdir -p "$WALLS/$2"
            di "" "Creada: $USERCFG/estilos/$2.conf  (y la carpeta de fondos $WALLS/$2)"
            di "" "Edítala con: micro $USERCFG/estilos/$2.conf" ;;
        exportar)   # estilo exportar <id> [dest] [--con-fondos] → <id>.irokai to share
            local id="${2:-}" dest="" con="" x; shift 2 2>/dev/null || true
            [ -n "$id" ] || die "Uso: irokai estilo exportar <estética> [carpeta destino] [--con-fondos]"
            for x in "$@"; do [ "$x" = --con-fondos ] && con=1 || dest="$x"; done
            cargar_estilo "$id" || die "No existe la estética «$id». Mira: irokai estilo lista"
            dest="${dest:-$HOME}"; [ -d "$dest" ] && dest="$dest/$id.irokai"
            python3 "$SHARE/esteticas_compartir.py" exportar "$(ruta_estilo "$id")" "$dest" ${con:+"$WALLS/$CARPETA"} || die "No se pudo exportar"
            echo "  ✔ $dest"
            [ -n "$con" ] && di "  ${c_d}" "Incluye los fondos de $WALLS/$CARPETA: compártelos solo si son tuyos o libres."
            return 0 ;;
        importar)   # estilo importar <file.irokai>: imported clean (nothing executable) along with its wallpapers
            [ -f "${2:-}" ] || die "Uso: irokai estilo importar <archivo.irokai>"
            local r id n
            r="$(python3 "$SHARE/esteticas_compartir.py" importar "$2" "$USERCFG/estilos" "$WALLS" "$SHARE/estilos")" || die "No se pudo importar"
            read -r id n <<< "$r"
            hecho "Estética «$id» importada${n:+ con $n fondo(s)}. Pruébala con: irokai estilo $id" ;;
        *)  # estilo <id> [wallpaper]: sets a wallpaper from its folder (that one, by name, if it's there) and so the look
            cargar_estilo "$1" || die "No existe la estética «$1». Mira: irokai estilo lista"
            local suyo=""; [[ "${2:-}" =~ ^[a-z0-9-]{1,60}$ ]] && [ -n "$CARPETA" ] && suyo="$WALLS/$CARPETA/$2.png"
            [ -f "$suyo" ] && { poner_fondo "$suyo" "$1"; return; }
            if [ -n "$CARPETA" ] && [ -d "$WALLS/$CARPETA" ] && [ "$CARPETA" != animados ] && \
               f=$(find -H "$WALLS/$CARPETA" -maxdepth 1 -xtype f -regextype posix-extended -iregex "$IMG_RE" | shuf -n1) && [ -n "$f" ]; then
                poner_fondo "$f" "$1"
                # safety net: if the wallpaper hook never fires (e.g. right after installing), apply it here
                ( sleep 2; [ "$(cat "$STATE/estilo" 2>/dev/null)" = "$1" ] || "$IROKAI_HOME/bin/irokai" estilo aplicar "$1" ) 8>&- 9>&- &
            elif [ "$CARPETA" = animados ]; then
                cmd_animado aleatorio
            else
                aplicar_estilo "$1"
            fi ;;
    esac
}
