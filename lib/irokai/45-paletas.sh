# shellcheck shell=bash
# 色界 Irokai CLI module: colour palettes, separate from the look's shape.
# COLORES_ELEGIDOS (irokai.conf): "" or "fondo" = colours from the wallpaper (default) · "<id>" = a named palette that
# stays whatever the wallpaper or look: one of share/temas/<id>.json (built in) or ~/.config/irokai/paletas/<id>.json (yours).
# aplicar_estilo() asks paleta_elegida_esquema() first, so changing look or wallpaper no longer changes the colours.

PALETAS_USUARIO="$CFG/irokai/paletas"
# internal palettes that live in the same folder (locked/vivid colours): never listed as the user's own
_paleta_interna() { [[ "$1" == IrokaiFija || "$1" == IrokaiViva || "$1" == Borrador ]]; }
BORRADOR="$STATE/paleta-borrador.json"   # the palette being edited (roles), shown live as "custom Borrador"
_editor() { python3 "$SHARE/paleta_editor.py" "$@"; }
_borrador_mostrar() { # live preview of the draft everywhere, without changing your saved choice
    mkdir -p "$PALETAS_USUARIO"; _editor construir "$BORRADOR" "$PALETAS_USUARIO/Borrador.json" Borrador || return 1
    color_scheme_set custom Borrador; plantillas_de_paleta
}

paleta_elegida() { local p="${COLORES_ELEGIDOS:-fondo}"; [ -n "$p" ] && echo "$p" || echo fondo; }
paleta_ruta() { # paleta_ruta <id> → its file (user's first), or fails
    [[ "$1" =~ ^[A-Za-z0-9_-]+$ ]] || return 1
    if [ -f "$PALETAS_USUARIO/$1.json" ] && ! _paleta_interna "$1"; then echo "$PALETAS_USUARIO/$1.json"
    elif [ -f "$SHARE/temas/${1,,}.json" ]; then echo "$SHARE/temas/${1,,}.json"
    else return 1; fi
}
# scheme for color_scheme_set, or nothing when the colours come from the wallpaper
paleta_elegida_esquema() {
    local p; p="$(paleta_elegida)"; [ "$p" = fondo ] && return 1
    if [ -f "$PALETAS_USUARIO/$p.json" ] && ! _paleta_interna "$p"; then echo "custom $p"
    elif [ -f "$SHARE/temas/${p,,}.json" ]; then echo "builtin $p"
    else return 1; fi
}
paleta_lista() { # id<TAB>name<TAB>origin<TAB>primary<TAB>surface<TAB>tertiary<TAB>8 swatches (comma separated)
    # (no empty fields: "read" with IFS=tab merges consecutive tabs, so the swatches ended up in the wrong column)
    local f id l=()
    for f in "$SHARE"/temas/*.json "$PALETAS_USUARIO"/*.json; do
        id="${f##*/}"; id="${id%.json}"; [ -f "$f" ] && ! _paleta_interna "$id" && l+=("$f")
    done
    # (one Python for all of them, the wallpaper's included: one each took 0.3 s every time the Centre's colours page opened)
    python3 -I -S - "$SHARE/" "$CACHE/paleta-rapida.json" "${l[@]}" <<'PY'
import json, os, sys
ROLES = ("surface", "surface_container_high", "on_surface", "primary", "secondary", "tertiary", "error", "outline")
sys.stdout.reconfigure(encoding="utf-8")
try:        # the wallpaper's colours right now
    d = json.load(open(sys.argv[2], encoding="utf-8")); p = d["dark"] if isinstance(d.get("dark"), dict) else d
    c = [p.get(k, "") for k in ROLES]; c = c if any(c) else None
except (OSError, ValueError, AttributeError, TypeError):
    c = None
c = c or "#1e1e2e,#313244,#cdd6f4,#89b4fa,#f5c2e7,#94e2d5,#f38ba8,#6c7086".split(",")
print("\t".join(["fondo", "Del fondo", "fondo", c[3], c[0], c[5], ",".join(c)]))
for f in sys.argv[3:]:
    try:
        d = json.load(open(f, encoding="utf-8")); p = d.get("dark") if isinstance(d.get("dark"), dict) else d
        id_ = os.path.basename(f)[:-5]; nombre = " ".join(str(d.get("nombre") or id_.replace("-", " ").title()).split())
        m = ",".join(p.get(k, "") for k in ROLES)
        print("\t".join([id_, nombre, "incluida" if f.startswith(sys.argv[1]) else "tuya", p.get("primary", p.get("mPrimary", "")),
                         p.get("surface", p.get("mSurface", "")), p.get("tertiary", p.get("mTertiary", "")), m]))
    except (OSError, ValueError, AttributeError, TypeError):
        pass      # a broken palette file never hides the others
PY
}
plantillas_de_paleta() { # fixed palette (not from the wallpaper) → terminal, borders, Discord and other apps' themes
    local pal="$CACHE/paleta-rapida.json" lado=dark; [ -f "$pal" ] || return 0; [ -f "$STATE/.claro" ] && lado=light
    local T="$SHARE/plantillas" pares=("$SHARE/plantillas/kitty.conf:$CFG/kitty/themes/noctalia.conf" "$SHARE/plantillas/hyprland.lua:$CFG/hypr/noctalia.lua")
    [ -f "$STATE/discord-aceptado" ] && pares+=("$NOCTALIA_TPL/discord/discord-midnight.css:$CACHE/vesktop/noctalia.theme.css")
    python3 "$SHARE/rapido.py" "$pal" "$lado" "${pares[@]}" 2>/dev/null
    ( nice -n 10 python3 "$SHARE/plantillas_apps.py" aplicar "$pal" >/dev/null 2>&1 ) 8>&- 9>&- &
    ( renice -n 10 $BASHPID >/dev/null 2>&1; plantillas_sistema "$pal" "$lado" ) 8>&- 9>&- &   # GTK, Qt, KDE, btop, cava
    bordes_vivo; kitty_colores
}
paleta_aplicar() { # re-apply colours everywhere with the current choice (keeps the look's shape)
    local e; e="$(cat "$STATE/estilo" 2>/dev/null || echo samurai)"
    if [ "$(paleta_elegida)" = fondo ]; then
        color_scheme_set wallpaper vibrant
        rm -f "$STATE/.rapido-ultimo"; colores_rapidos "$(imagen_actual)" >/dev/null
    fi
    IROKAI_DESDE_FONDO=1 aplicar_estilo "$e" >/dev/null
    [ "$(paleta_elegida)" = fondo ] || plantillas_de_paleta
}
cmd_paleta() {
    case "${1:-actual}" in
        actual) paleta_elegida ;;
        lista)  paleta_lista ;;
        poner|usar)
            local id="${2:-}"; [ -n "$id" ] || die "Uso: irokai paleta poner <fondo|nombre>  (mira: irokai paleta lista)"
            [ "$id" = fondo ] || paleta_ruta "$id" >/dev/null || die "No existe la paleta «$id». Mira: irokai paleta lista"
            historial_guardar "Antes de los colores «$id»"
            conf_set COLORES_ELEGIDOS "$id"; COLORES_ELEGIDOS="$id"
            paleta_aplicar
            echo "$id" > "$STATE/.paleta-ultima"
            [ "$id" = fondo ] && aviso "Colores del fondo" "Cada fondo trae los suyos" palette || aviso "Colores: $id" "Se quedan aunque cambies de fondo o de estética" palette ;;
        guardar) # guardar <name>: the colours on screen now, as a palette of yours
            local n="${2:-}"; [[ "$n" =~ ^[A-Za-z0-9_-]+$ ]] || die "Uso: irokai paleta guardar <nombre> (letras sin tilde, números, - y _)"
            _paleta_interna "$n" && die "Ese nombre está reservado"
            [ -f "$CACHE/paleta-rapida.json" ] || die "Todavía no hay colores que guardar"
            mkdir -p "$PALETAS_USUARIO"
            python3 - "$CACHE/paleta-rapida.json" "$PALETAS_USUARIO/$n.json" "$n" <<'PY' || die "No se pudo guardar"
import json, os, sys
p = json.load(open(sys.argv[1])); p = p.get("dark", p) if isinstance(p.get("dark"), dict) else p
t = sys.argv[2] + ".tmp"; json.dump({"nombre": sys.argv[3], "dark": p}, open(t, "w"), indent=1); os.replace(t, sys.argv[2])
PY
            hecho "Guardada: $n  (ponla con: irokai paleta poner $n)" ;;
        crear) # crear <name> <#hex> [#hex] [#hex] [--claro]: a whole palette from 1-3 colours (the rest is worked out readable)
            local n="${2:-}"; [[ "$n" =~ ^[A-Za-z0-9_-]+$ ]] && [[ "${3:-}" =~ ^#?[0-9a-fA-F]{6}$ ]] \
                || die "Uso: irokai paleta crear <nombre> <#rrggbb> [#rrggbb] [#rrggbb] [--claro]"
            _paleta_interna "$n" && die "Ese nombre está reservado"
            local x; for x in "${@:3}"; do [[ "$x" == --claro || "$x" =~ ^#?[0-9a-fA-F]{6}$ ]] || die "Color no válido: $x"; done
            mkdir -p "$PALETAS_USUARIO"
            python3 "$SHARE/temas/crear.py" propia "$PALETAS_USUARIO/$n.json" "$n" "${@:3}" || die "No se pudo crear"
            hecho "Creada: $n  (ponla con: irokai paleta poner $n)" ;;
        editar) # the from-scratch editor: editar empezar <id|fondo|vacia> · poner <colour> <#hex> · ver · guardar <name> · cancelar
            case "${2:-ver}" in
                empezar) local de="${3:-vacia}" src
                    if [ "$de" = vacia ]; then src=vacia
                    elif [ "$de" = fondo ]; then src="$CACHE/paleta-rapida.json"
                    else src="$(paleta_ruta "$de")" || die "No existe la paleta «$de»"; fi
                    mkdir -p "$STATE"; _editor empezar "$BORRADOR" "$src" || die "No se pudo empezar"
                    echo "$(paleta_elegida)" > "$STATE/.paleta-antes-editar"
                    _borrador_mostrar; hecho "Editando (desde $de). Cambia colores con: irokai paleta editar poner <color> <#rrggbb>" ;;
                poner) [ -f "$BORRADOR" ] || cmd_paleta editar empezar fondo >/dev/null
                    _editor poner "$BORRADOR" "${@:3}" || die "Uso: irokai paleta editar poner <color> <#rrggbb>  (colores: irokai paleta editar ver)"
                    _borrador_mostrar ;;
                sorprendeme|generar) [ -f "$BORRADOR" ] || cmd_paleta editar empezar fondo >/dev/null
                    _editor generar "$BORRADOR" "${3:-}" || die "No se pudo generar"; _borrador_mostrar ;;
                retocar) [ -f "$BORRADOR" ] || cmd_paleta editar empezar fondo >/dev/null
                    _editor retocar "$BORRADOR" "${3:-}" || die "Uso: irokai paleta editar retocar <vivo|suave|calido|frio|claro|oscuro|contraste>"
                    _borrador_mostrar ;;
                ver) [ -f "$BORRADOR" ] || cmd_paleta editar empezar fondo >/dev/null 2>&1; _editor ver "$BORRADOR" ;;
                guardar) local n="${3:-}"; [[ "$n" =~ ^[A-Za-z0-9_-]+$ ]] || die "Uso: irokai paleta editar guardar <nombre> (letras sin tilde, números, - y _)"
                    _paleta_interna "$n" && die "Ese nombre está reservado"; [ -f "$BORRADOR" ] || die "No estás editando ninguna paleta"
                    mkdir -p "$PALETAS_USUARIO"; _editor construir "$BORRADOR" "$PALETAS_USUARIO/$n.json" "$n" || die "No se pudo guardar"
                    rm -f "$BORRADOR" "$PALETAS_USUARIO/Borrador.json" "$STATE/.paleta-antes-editar"
                    IROKAI_SIN_HISTORIAL=1 cmd_paleta poner "$n" >/dev/null; hecho "Guardada y puesta: $n" ;;
                cancelar) rm -f "$BORRADOR" "$PALETAS_USUARIO/Borrador.json"
                    local antes; antes="$(cat "$STATE/.paleta-antes-editar" 2>/dev/null || echo fondo)"; rm -f "$STATE/.paleta-antes-editar"
                    IROKAI_SIN_HISTORIAL=1 cmd_paleta poner "$antes" >/dev/null; hecho "Sin cambios: vuelven tus colores" ;;
                *) die "Uso: irokai paleta editar empezar <paleta|fondo|vacia> | poner <color> <#rrggbb> | sorprendeme | retocar <cómo> | ver | guardar <nombre> | cancelar" ;;
            esac ;;
        exportar) # exportar <id> [folder]: a .irokai-colores file to share (only colours)
            local n="${2:-}" src dest; [ "$n" = fondo ] && src="$CACHE/paleta-rapida.json" || src="$(paleta_ruta "$n")" || die "Uso: irokai paleta exportar <paleta> [carpeta]"
            dest="${3:-$HOME}"; [ -d "$dest" ] && dest="$dest/$n.irokai-colores"
            _editor exportar "$src" "$dest" "$n" || die "No se pudo exportar"
            echo "$dest" ;;
        importar) set -- "$1" "${2/#\~/$HOME}"; [ -f "${2:-}" ] || die "Uso: irokai paleta importar <archivo.irokai-colores>"
            local id; id="$(_editor importar "$2" "$PALETAS_USUARIO")" || die "No se pudo importar: no parece una paleta de Irokai"
            hecho "Importada: $id  (ponla con: irokai paleta poner $id)" ;;
        borrar|quitar)
            local n="${2:-}"; [ -f "$PALETAS_USUARIO/$n.json" ] && ! _paleta_interna "$n" || die "Solo se pueden borrar tus paletas"
            rm -f "$PALETAS_USUARIO/$n.json"
            [ "$(paleta_elegida)" = "$n" ] && cmd_paleta poner fondo >/dev/null
            hecho "Borrada: $n" ;;
        rotar|siguiente) # the next one among your favourites (COLORES_ROTAR) or among all
            local todas act sig; act="$(paleta_elegida)"
            if [ -n "${COLORES_ROTAR:-}" ]; then todas="$COLORES_ROTAR"; else todas="$(paleta_lista | cut -f1 | tr '\n' ' ')"; fi
            sig="$(echo $todas | tr ' ' '\n' | awk -v a="$act" 'NR==1{p=$0} f{print; f=0; e=1; exit} $0==a{f=1} END{if(!e) print p}')"
            IROKAI_SIN_HISTORIAL=1 cmd_paleta poner "${sig:-fondo}" ;;
        terminal) # terminal <id|igual>: the terminal with its own palette (a colour zone), or like the desktop
            local id="${2:-}"; [ -n "$id" ] || die "Uso: irokai paleta terminal <paleta|igual>"
            if [ "$id" = igual ] || [ "$id" = fondo ]; then conf_set COLORES_TERMINAL ""; COLORES_TERMINAL=""
                paleta_aplicar >/dev/null 2>&1; [ "$(paleta_elegida)" = fondo ] && kitty_colores
                hecho "La terminal usa los colores del escritorio"
            else paleta_ruta "$id" >/dev/null || die "No existe la paleta «$id»"
                conf_set COLORES_TERMINAL "$id"; COLORES_TERMINAL="$id"; kitty_colores; hecho "Terminal: $id"; fi ;;
        cada) # cada <no|hora|3h|dia>: change palette by itself (the 15-minute timer calls paleta_rotar_auto)
            case "${2:-}" in no|hora|3h|dia) conf_set COLORES_ROTAR_CADA "$2"; COLORES_ROTAR_CADA="$2"; temporizador_fondo; date +%s > "$STATE/.paleta-rotada"
                hecho "Cambio de colores: $2" ;; *) die "Uso: irokai paleta cada <no|hora|3h|dia>" ;; esac ;;
        favoritas) # favoritas <id …>: the ones "rotar" goes through (empty = all)
            shift; conf_set COLORES_ROTAR "$*"; hecho "Rotación: ${*:-todas}" ;;
        *) die "Uso: irokai paleta [actual | lista | poner <fondo|nombre> | guardar <nombre> | crear <nombre> <#color…> [--claro] | editar … | exportar <nombre> | importar <archivo> | borrar <nombre> | rotar | cada <no|hora|3h|dia> | terminal <paleta|igual> | favoritas <nombres…>]" ;;
    esac
}

paleta_rotar_auto() { # from the timer (_horario): next palette when its time has come; never while editing one
    local cada="${COLORES_ROTAR_CADA:-no}" seg ultima ahora
    case "$cada" in hora) seg=3600 ;; 3h) seg=10800 ;; dia) seg=86400 ;; *) return 0 ;; esac
    [ -f "$BORRADOR" ] && return 0
    ahora="$(date +%s)"; ultima="$(cat "$STATE/.paleta-rotada" 2>/dev/null || echo 0)"; [[ "$ultima" =~ ^[0-9]+$ ]] || ultima=0
    [ $((ahora - ultima)) -ge $((seg - 60)) ] || return 0   # (1 min of slack: the timer fires every 15 min, not exactly on the hour)
    echo "$ahora" > "$STATE/.paleta-rotada"
    cmd_paleta rotar >/dev/null 2>&1
}
