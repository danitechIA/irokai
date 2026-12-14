# shellcheck shell=bash
# 色界 Irokai CLI module: Generated Hyprland files (look variables, borders, colours) and reloads.
# Sourced by bin/irokai (in file-name order, which is the original order: some modules set variables at load time).
# Uses the globals set up in bin/irokai: IROKAI_HOME, SHARE, CFG, USERCFG, STATE, CACHE, CONF and the settings in irokai.conf.

# ─────────────────────────────── Hyprland files ───────────────────────────────
HYPR_IROKAI="$CFG/hypr/config/irokai"
escribir_ajustes_hypr() { # writes irokai/ajustes.lua from the current state
    mkdir -p "$HYPR_IROKAI"
    local e="$(cat "$STATE/estilo" 2>/dev/null || echo samurai)"
    [[ "$e" =~ ^[A-Za-z0-9_-]+$ ]] || e=samurai   # ends up inside Lua that Hyprland runs
    cargar_estilo "$e" || return
    mezclar_paleta_imagen
    local anim="$ANIMACIONES"; [ "$anim" = auto ] && anim="${ANIMACION:-fluida}"
    local modo; modo="$(cat "$STATE/modo" 2>/dev/null || echo normal)"
    [ "$modo" != normal ] && anim=minima          # game/power-saving mode: minimal animations
    [[ "$anim" =~ ^[a-z0-9_-]+$ ]] && [ -f "$SHARE/animaciones/$anim.lua" ] || anim=fluida
    # Hyprland executes this file, so only values of the expected shape get in, whatever look they came from
    local h=($HUECOS) num='^[0-9]{1,3}$'
    [[ "${h[0]:-}" =~ $num ]] || h[0]=5; [[ "${h[1]:-}" =~ $num ]] || h[1]=12
    [[ "${REDONDEO:-}" =~ $num ]] || REDONDEO=10; [[ "${BORDE:-}" =~ $num ]] || BORDE=2
    [[ "${ACENTO:-}" =~ ^[0-9a-fA-F]{6}$ ]] || ACENTO=c62828
    cat > "$HYPR_IROKAI/ajustes.lua" <<EOF
-- Generado por «irokai». No lo edites a mano: usa «irokai estilo», «irokai sonidos», «irokai animaciones».
IROKAI_ESTILO     = "$e"
IROKAI_ACENTO     = "rgb(${ACENTO:-c62828})"
IROKAI_REDONDEO   = ${REDONDEO:-10}
IROKAI_BORDE      = ${BORDE:-2}
IROKAI_HUECO_IN   = ${h[0]:-5}
IROKAI_HUECO_OUT  = ${h[1]:-12}
IROKAI_ANIMACION  = "$anim"
IROKAI_SONIDOS    = $([ "$SONIDOS" = si ] && [ "$SONIDOS_NIVEL" = todo ] && [ "$modo" = normal ] && echo true || echo false)
IROKAI_MODO       = "$modo"
IROKAI_SONIDO_CMD = "pw-play --volume ${SONIDOS_VOLUMEN:-0.5} "
IROKAI_SND_ABRIR  = "$(ruta_sonido abrir)"
IROKAI_SND_CERRAR = "$(ruta_sonido cerrar)"
IROKAI_SND_ESCRITORIO = "$(ruta_sonido escritorio)"
EOF
    cp "$SHARE/animaciones/_curvas.lua" "$HYPR_IROKAI/curvas.lua"
    cp "$SHARE/animaciones/$anim.lua" "$HYPR_IROKAI/animaciones.lua"
}
recargar_hypr() { tiene hyprctl && hyprctl reload config-only >/dev/null 2>&1; }
vesktop_tema() { # Discord/Vesktop without lag: a fixed theme plus live colours through quickCss (see share/vesktop_tema.py)
    local t="$NOCTALIA_TPL/discord/template.toml" c="$CACHE/vesktop" v="$CFG/vesktop"
    [ -f "$t" ] && [ -d "$v" ] || return 0
    mkdir -p "$c"
    # Noctalia would write 3 themes straight into Vesktop's folder: send them to the cache instead
    grep -q 'XDG_CONFIG_HOME/vesktop/themes' "$t" && sed -i "s|\$XDG_CONFIG_HOME/vesktop/themes/|$c/|" "$t"
    rm -f "$v/themes/noctalia-material.theme.css" "$v/themes/discord-system24.css"
    [ -s "$c/noctalia.theme.css" ] && python3 "$SHARE/vesktop_tema.py" "$c/noctalia.theme.css" "$v"
    return 0
}
vesktop_esperar() { # as soon as Noctalia regenerates the theme (3 s max), apply the colours
    local c="$CACHE/vesktop/noctalia.theme.css" m="$STATE/.vesktop.marca" i
    touch "$m"
    for i in $(seq 30); do [ "$c" -nt "$m" ] && break; sleep 0.1; done
    vesktop_tema
}
NOCT_VIVA="$CFG/noctalia/palettes/IrokaiViva.json"
# Custom colours (Settings → Wallpapers and colours): intensity, and which wallpaper colour is the main one.
# Anything other than the defaults runs the wallpaper palette through paleta_viva.py and uses the "custom IrokaiViva" scheme.
# PALETA_VIVA=si (old setting) means intensity "intensa".
colores_k() { case "${COLORES_INTENSIDAD:-$([ "$PALETA_VIVA" = si ] && echo intensa || echo normal)}" in
    suave) echo -0.6 ;; viva) echo 0.8 ;; intensa) echo 1.4 ;; *) echo 0 ;; esac; }
viva_activa() { { [ "$(colores_k)" != 0 ] || [ "${COLORES_ACENTO:-primary}" != primary ] || [ -n "${COLORES_PROPIOS:-}" ]; } && [[ "$(cat "$STATE/.colores" 2>/dev/null || echo wallpaper)" == wallpaper* ]]; }
paleta_viva_aplicar() { # paleta_viva_aplicar <palette.json>: the wallpaper palette with the chosen intensity and accent
    viva_activa || return 0
    mkdir -p "${NOCT_VIVA%/*}"
    python3 "$SHARE/paleta_viva.py" "$1" "$NOCT_VIVA" "$(colores_k)" --m3 "$1" --acento "${COLORES_ACENTO:-primary}" --propios "${COLORES_PROPIOS:-}" 2>/dev/null || return 0
    color_scheme_set custom IrokaiViva   # the desktop rebuilds its palette (not in the background: that overwrote what colores_rapidos had just written)
}
plantillas_sistema() { # plantillas_sistema <palette.json> <dark|light>: GTK 3/4, Qt, KDE colour scheme, btop and cava
    # Noctalia applied these in Irokai 2.x; under Irokai Shell nobody did (GTK and btop stuck since 01/12, Qt since 24/11).
    # Noctalia's own templates, filled from Irokai's palette (so a black-and-white wallpaper stays black and white).
    tiene noctalia && [ -f /usr/share/noctalia/assets/templates/gtk/gtk3.css ] || return 0
    local pal="$1" lado="${2:-dark}" tj="$CACHE/paleta-sistema.json" firma
    firma="$(cat "$pal" 2>/dev/null | md5sum | cut -c1-12)$lado"
    [ "$firma" = "$(cat "$STATE/.plantillas-sistema" 2>/dev/null)" ] && return 0   # same colours: nothing to rewrite
    python3 -c 'import json,sys; p=json.load(open(sys.argv[1])); p=p.get("colors",p); json.dump({"dark":p,"light":p},open(sys.argv[2],"w"))' "$pal" "$tj" 2>/dev/null || return 0
    noctalia theme --theme-json "$tj" --default-mode "$lado" -c "$SHARE/plantillas/apps-sistema.toml" >/dev/null 2>&1 && echo "$firma" > "$STATE/.plantillas-sistema"
}
colores_rapidos() { # colores_rapidos <image>: recolour everything at the same moment as the desktop (~0.1 s)
    # The desktop repaints right away but other apps' theme files get written later. So, as soon as the wallpaper
    # changes, the same palette is generated here (30 ms) with the same palette generator (paleta_m3.py)
    # and applied to the terminal, borders, Discord and VS Code at once. When the slower writer catches up
    # it produces identical files, so nothing flickers.
    local img="$1"; colores_fijos >/dev/null && img="$(colores_fijos)"   # locked colours: always from that image
    [ -f "$img" ] || return 0
    [[ "$(cat "$STATE/.colores" 2>/dev/null || echo wallpaper)" == wallpaper* ]] || return 0   # classic theme: fixed colours
    local marca="$CACHE/.ui-cambio"
    touch "$STATE/.rapido-ultimo"
    local esq; esq="$(cat "$STATE/.esquema" 2>/dev/null)"; esq="${esq:-vibrant}"
    esq="$(esquema_para "wallpaper $esq")"; esq="${esq##* }"   # black-and-white image: monochrome (vibrant makes up a colour)
    local modo="--dark"; [ -f "$STATE/.claro" ] && modo="--light"
    local T="$SHARE/plantillas" pal="$CACHE/paleta-rapida.json" lado="dark"
    [ "$modo" = --light ] && lado="light"
    mkdir -p "$CACHE"
    palette_from_image "$img" "$esq" "$modo" "$pal" || return 0
    if colores_fijos >/dev/null; then   # locked: the same colours as the IrokaiFija scheme, without a second repaint
        python3 "$SHARE/paleta_viva.py" "$pal" "$NOCT_FIJA" "$(colores_k)" --m3 "$pal" --acento "${COLORES_ACENTO:-primary}" --propios "${COLORES_PROPIOS:-}" 2>/dev/null
    else paleta_viva_aplicar "$pal"; fi
    local pares=("$SHARE/plantillas/kitty.conf:$CFG/kitty/themes/noctalia.conf" "$T/hyprland.lua:$CFG/hypr/noctalia.lua")
    local vst; vst="$(ls "$HOME"/.vscode/extensions/noctalia.noctaliatheme-*/themes/NoctaliaTheme-color-theme.json 2>/dev/null | tail -1)"
    if [ -n "$vst" ] && [ -z "${IROKAI_PRUEBA_SINVS:-}" ]; then
        # VS Code recomputes its whole theme on every change, which is expensive. A single change goes through at once;
        # a burst (<0.6 s apart) only applies the last one, once the burst is over.
        local ahora ult; ahora=$(date +%s%3N); ult=$(cat "$STATE/.vscode-ult" 2>/dev/null || echo 0)
        if (( ahora - ult > 600 )); then
            pares+=("$NOCTALIA_TPL/vscode/vscode.json:$vst"); echo "$ahora" > "$STATE/.vscode-ult"
        else
            local pend="$CACHE/paleta-vscode-$ahora.json"; cp "$pal" "$pend"; echo "$pend" > "$STATE/.vscode-pendiente"
            ( sleep 0.6; if [ "$(cat "$STATE/.vscode-pendiente" 2>/dev/null)" = "$pend" ]; then
                  python3 "$SHARE/rapido.py" "$pend" "$lado" "$NOCTALIA_TPL/vscode/vscode.json:$vst"
                  date +%s%3N > "$STATE/.vscode-ult"; fi; rm -f "$pend" ) 8>&- 9>&- &
        fi
    fi
    [ -f "$STATE/discord-aceptado" ] && pares+=("$NOCTALIA_TPL/discord/discord-midnight.css:$CACHE/vesktop/noctalia.theme.css")
    python3 "$SHARE/rapido.py" "$pal" "$lado" "${pares[@]}"   # VS Code and Discord first: they're the slowest to repaint
    ( nice -n 10 python3 "$SHARE/plantillas_apps.py" aplicar "$pal" >/dev/null 2>&1 ) 8>&- 9>&- &   # the rest of the matching app themes
    ( renice -n 10 $BASHPID >/dev/null 2>&1; plantillas_sistema "$pal" "$lado" ) 8>&- 9>&- &   # GTK, Qt, KDE, btop, cava (Noctalia did it in 2.x)
    # terminal greeting: in step with the colours (for the look that's about to apply: animated or the folder's)
    ( local e=animados; [[ "$img" == "$STATE/fotogramas/"* ]] || e="$(estilo_de_carpeta "$(categoria_de "$(a_original "$img")")" || cat "$STATE/estilo")"
      bienvenida "$e" "$img" ) 8>&- 9>&- &
    # Terminal and borders: as soon as Noctalia's UI applies the palette (its plugin watches every frame and leaves the
    # .ui-cambio marker); if that doesn't arrive within 0.5 s, apply anyway.
    # old kitty (no remote control) reloads everything and takes ~0.2 s, so it gets told now to finish in step
    grep -qE '@kitty-[0-9]+' /proc/net/unix 2>/dev/null || kitty_colores
    # Only Noctalia's UI leaves that marker. Under Irokai Shell it never arrives, and every wallpaper change used to sit
    # out the full ~0.58 s, 70 % of the time "irokai fondo" took.
    if pgrep -x noctalia >/dev/null; then
        local i; for i in $(seq 100); do [ "$marca" -nt "$STATE/.rapido-ultimo" ] && break; sleep 0.005; done
    fi
    bordes_vivo &
    kitty_colores
    wait
}
sincro_espera() { # sincro_espera <freshly written file>: the meeting point for every colour change
    # VS Code is the slowest (its theme gets written ~0.1 s later and then takes a while to paint).
    # If it's open, terminal, borders and Discord wait for its theme plus a margin, so they all switch together.
    local ref="$1" vst i
    vst="$(ls "$HOME"/.vscode/extensions/noctalia.noctaliatheme-*/themes/NoctaliaTheme-color-theme.json 2>/dev/null | tail -1)"
    [ -n "$vst" ] && pgrep -x code >/dev/null 2>&1 || return 0
    for i in $(seq 24); do [ "$vst" -nt "$ref" ] && break; sleep 0.05; done
    sleep "${IROKAI_SYNC_VSCODE:-0.3}"
}
kitty_colores() { # new colours in EVERY kitty window without reloading its whole config
    local tema="$CFG/kitty/themes/noctalia.conf" s hecho=0
    [ -f "$tema" ] || return 0
    # colour zone: the terminal can have its own palette (irokai paleta terminal <id>), whatever the desktop's
    local pt; [ -n "${COLORES_TERMINAL:-}" ] && pt="$(paleta_ruta "$COLORES_TERMINAL" 2>/dev/null)" \
        && python3 "$SHARE/rapido.py" "$pt" dark "$SHARE/plantillas/kitty.conf:$tema" 2>/dev/null
    [ "${TERMINAL_LEGIBLE:-si}" = si ] && python3 "$SHARE/terminal_legible.py" "$tema" 2>/dev/null   # red, green, blue… readable on any wallpaper
    local firma; firma="$(md5sum < "$tema" | cut -c1-16)"
    [ "$firma" = "$(cat "$STATE/.kitty.firma" 2>/dev/null)" ] && return 0
    echo "$firma" > "$STATE/.kitty.firma"
    # kitty listens on abstract sockets "@kitty-<pid>" (listen_on in kitty.conf): only the colours change
    for s in $(grep -oE '@kitty-[0-9]+' /proc/net/unix 2>/dev/null | sort -u); do
        kitten @ --to "unix:$s" set-colors --all --configured "$tema" >/dev/null 2>&1 && hecho=1
    done
    # old kitty without remote control: full reload (slower)
    [ "$hecho" = 1 ] || pkill -USR1 -x kitty 2>/dev/null
    return 0
}
bordes_vivo() { # desktop colours → Hyprland borders instantly, no reload. Triggered by irokai-bordes.path
    local acento; acento="$(sed -n 's/^IROKAI_ACENTO *= *"\(.*\)"/\1/p' "$HYPR_IROKAI/ajustes.lua" 2>/dev/null)"
    hyprctl eval "package.loaded['noctalia']=nil
        local ok, n = pcall(require, 'noctalia'); if ok then n.apply_theme()
        hl.config({ general = { col = { active_border = { colors = { n.colors.primary, n.colors.secondary }, angle = 45 } } } })
        -- setting the border size again forces Hyprland to repaint borders NOW (otherwise it waits for the window to redraw)
        hl.config({ general = { border_size = IROKAI_BORDE or 2 } }) end" >/dev/null 2>&1
}
refrescar_hypr() { # no stutter: colour-only changes are applied live; a full reload only when something else changed
    tiene hyprctl || return 0
    local a="$HYPR_IROKAI/ajustes.lua" h; h="$(grep -v '^IROKAI_ACENTO' "$a" 2>/dev/null | cat - "$HYPR_IROKAI/animaciones.lua" 2>/dev/null | md5sum | cut -c1-16)"
    if [ "$h" = "$(cat "$STATE/.ajustes.hash" 2>/dev/null)" ]; then
        local acento; acento="$(sed -n 's/^IROKAI_ACENTO *= *"\(.*\)"/\1/p' "$a")"
        hyprctl eval "package.loaded['noctalia']=nil; IROKAI_ACENTO='$acento'
            local ok, n = pcall(require, 'noctalia'); if ok then n.apply_theme()
            hl.config({ general = { col = { active_border = { colors = { n.colors.primary, n.colors.secondary }, angle = 45 } } } }) end" >/dev/null 2>&1 \
            || recargar_hypr
    else
        recargar_hypr && echo "$h" > "$STATE/.ajustes.hash"
    fi
}
