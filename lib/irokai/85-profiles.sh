# shellcheck shell=bash
# 色界 Irokai CLI module: Profiles, store, games.
# Sourced by bin/irokai (in file-name order, which is the original order: some modules set variables at load time).
# Uses the globals set up in bin/irokai: IROKAI_HOME, SHARE, CFG, USERCFG, STATE, CACHE, CONF and the settings in irokai.conf.

version_mayor() { [ "$(printf '%s\n%s\n' "$1" "$2" | sort -V | tail -1)" = "$1" ] && [ "$1" != "$2" ]; }   # $1 > $2?
vuelta_atras() { # can an update that breaks something be rolled back? si | sin-menu | sin-instantaneas | no-aplica
    # CachyOS with Btrfs + Limine: snap-pac takes a snapshot before every pacman run and limine-snapper-sync adds it to the
    # boot menu. That service isn't enabled on every install (reported on the CachyOS forum).
    { [ "$(findmnt -no FSTYPE / 2>/dev/null)" = btrfs ] && tiene limine; } || { echo no-aplica; return; }
    ls "${IROKAI_HOOKS:-/usr/share/libalpm/hooks}"/*snap-pac-pre.hook >/dev/null 2>&1 || { echo sin-instantaneas; return; }
    systemctl is-enabled limine-snapper-sync.service >/dev/null 2>&1 && echo si || echo sin-menu
}
# Profiles: the whole desktop under a name (layout, panels, look, wallpaper and colours) to come back to later
PERFILES="$USERCFG/perfiles"
PERFIL_CLAVES="COLORES_TERMINAL COLORES_ROTAR COLORES_ROTAR_CADA COLORES_INTENSIDAD COLORES_ACENTO ANIMACIONES RENDIMIENTO SONIDOS SONIDOS_NIVEL ESTETICA_AUTO PALETA_POR_FONDO FONDOS_SOLO_FAVORITOS"
perfil_repetidos() { python3 "$SHARE/perfil_escritorio.py" repetidos "$PERFILES" "$(cat "$STATE/perfil" 2>/dev/null)" "${PERFIL_EXTERNA:-}" "${PERFIL_PORTATIL:-}" "${PERFIL_DIA:-}" "${PERFIL_NOCHE:-}" 2>/dev/null; }
perfil_nombre() { # perfil_nombre <folder> <default> [wanted]: a name "poner" accepts: starts with a letter or digit and leaves room for " 2"
    # ("_…" is internal and hidden from the list: only when asked for, never because a package says so)
    python3 - "$@" <<'PY'
import json, sys
n = (sys.argv + [""] * 4)[3]
if not n:
    try: n = str(json.load(open(sys.argv[1] + "/ficha.json", encoding="utf-8")).get("nombre", ""))
    except (OSError, ValueError, AttributeError): pass
limpio = " ".join("".join(c for c in n if c.isalnum() or c in " _-").split()).lstrip(" _-")[:24].rstrip(" _-")
print(("_" if sys.argv[3:] and sys.argv[3].startswith("_") else "") + (limpio or sys.argv[2]))
PY
}
perfil_recibir() { # perfil_recibir <folder> <name> [store id]: moves an unpacked profile in and leaves its final name in PERFIL_RECIBIDO.
    # One you already have isn't saved again: every "Ponerlo" in the Store used to leave another copy ("cyber 2" … "cyber 17").
    local t="$1" nn="$2" id="${3:-}" ya="" base k=2
    [ -n "$id" ] && printf '%s %s\n' "$id" "$(python3 "$SHARE/perfil_escritorio.py" firma "$t")" > "$t/origen"
    mkdir -p "$PERFILES"
    [[ "$nn" == _* ]] || ya="$(python3 "$SHARE/perfil_escritorio.py" igual "$PERFILES" "$t" "$id" 2>/dev/null)"
    if [ -n "$ya" ]; then
        # its own picture stays; everything else is what has just arrived (same content, or the Store's newer version)
        [ -f "$PERFILES/$ya/vista.jpg" ] && [ ! -f "$t/vista.jpg" ] && cp -p "$PERFILES/$ya/vista.jpg" "$t/vista.jpg"
        rm -rf "${PERFILES:?}/$ya"; nn="$ya"
    else base="$nn"; while [ -e "$PERFILES/$nn" ]; do nn="$base $k"; k=$((k + 1)); done; fi
    mv "$t" "$PERFILES/$nn"; PERFIL_RECIBIDO="$nn"
}
cmd_perfil() { # perfil [lista|guardar <name>|poner <name>|borrar <name>]
    local n="${2:-}" d
    case "${1:-lista}" in
        lista) [ -d "$PERFILES" ] && for d in "$PERFILES"/*/; do d="${d%/}"; [ -d "$d" ] && [[ "${d##*/}" != _* ]] && printf '%s\n' "${d##*/}"; done | sort -fV; return 0 ;;   # ("_…" names are internal: store previews; "cyber 2" goes before "cyber 10")
        importar) ;;   # (the 2nd argument is a file, not a name)
        limpiar) local q=0; while IFS= read -r d; do [ -n "$d" ] && [ -d "$PERFILES/$d" ] && rm -rf "${PERFILES:?}/$d" && q=$((q + 1)); done < <(perfil_repetidos)
                 [ "$q" = 0 ] && di "  " "No hay escritorios repetidos" || hecho "Copias iguales quitadas: $q"
                 return 0 ;;
        soltar) rm -f "$STATE/perfil"; return 0 ;;   # an example desktop was put on: none of yours is the current one any more (the Centre kept marking it)
    esac
    [ "$1" = importar ] || 
    [[ "$n" =~ ^_?[[:alnum:]][[:alnum:]\ _-]{0,30}$ ]] || die "Uso: irokai perfil guardar|poner|borrar <nombre> (letras, números, espacios, - y _)"
    d="$PERFILES/$n"
    case "$1" in
        guardar)
            mkdir -p "$d"
            cp "$USERCFG/apariencia.conf" "$d/apariencia.conf" 2>/dev/null || rm -f "$d/apariencia.conf"
            local k; for k in $PERFIL_CLAVES; do grep -m1 "^$k=" "$CONF"; done > "$d/irokai.conf"
            # the colours: always written (an old conf without the key means "from the wallpaper"); your own palette goes
            # inside the profile so it still works after deleting it or on another computer
            echo "COLORES_ELEGIDOS=$(paleta_elegida)" >> "$d/irokai.conf"; rm -f "$d/paleta.json"
            [[ "$(paleta_ruta "$(paleta_elegida)" 2>/dev/null)" == "$PALETAS_USUARIO"/* ]] && cp "$(paleta_ruta "$(paleta_elegida)")" "$d/paleta.json"
            cat "$STATE/estilo" > "$d/estilo" 2>/dev/null
            if [ -f "$STATE/animado" ]; then echo "animado $(cat "$STATE/animado")" > "$d/fondo"; else echo "fijo $(cat "$STATE/fondo" 2>/dev/null)" > "$d/fondo"; fi
            cp "$FIJOS" "$d/colores-fijos" 2>/dev/null || rm -f "$d/colores-fijos"
            if [ -f "$STATE/.claro" ]; then echo claro > "$d/modo-color"; else echo oscuro > "$d/modo-color"; fi   # light or dark
            # the whole desktop (bar, pieces, dock, design, motion, widgets…), shareable settings only
            # (IROKAI_AJUSTES_ANTES: the desktop service already changed them and passes them as they were)
            if [ -n "${IROKAI_AJUSTES_ANTES:-}" ]; then printf '%s\n' "$IROKAI_AJUSTES_ANTES" > "$d/escritorio.json"
            elif shell_vivo; then qs_ipc ajuste exportar > "$d/escritorio.json"; else python3 "$SHARE/perfil_escritorio.py" exportar "$CFG/irokai/shell.json" > "$d/escritorio.json" 2>/dev/null; fi
            [ -s "$d/escritorio.json" ] || rm -f "$d/escritorio.json"
            # preview (no panels open): the focused display, small
            [ -z "${IROKAI_SIN_VISTA:-}" ] && command -v grim >/dev/null && [ -n "${WAYLAND_DISPLAY:-}" ] && { qs_ipc panel cerrar >/dev/null; sleep 0.4
                grim -s 0.35 -t jpeg -q 80 "$d/vista.jpg" 2>/dev/null || rm -f "$d/vista.jpg"; }
            [[ "$n" == _* ]] || echo "$n" > "$STATE/perfil"      # (the Centre marks the one that is on)
            hecho "Perfil «$n» guardado" ;;
        poner)
            [ -d "$d" ] || die "No existe el perfil «$n». Mira: irokai perfil lista"
            [[ "$n" == _* ]] || historial_guardar "Antes del perfil «$n»"   # so it can be undone (internal ones — history, store trial — have their own way back)
            if [[ "$n" == _* ]]; then rm -f "$STATE/perfil"; else echo "$n" > "$STATE/perfil"; fi
            local carpeta_perfil="$d"   # (other functions assign "d" without "local", so escritorio.json was being looked up in the looks folder)
            if [ -f "$d/apariencia.conf" ]; then cp "$d/apariencia.conf" "$USERCFG/apariencia.conf"; else rm -f "$USERCFG/apariencia.conf"; fi
            local l; while IFS= read -r l; do [[ "$l" =~ ^([A-Z_]+)=([^#]*) ]] && { local val="${BASH_REMATCH[2]}"; val="${val%"${val##*[! ]}"}"; conf_set "${BASH_REMATCH[1]}" "$val"; }; done < "$d/irokai.conf"   # (values may hold spaces: COLORES_ROTAR)
            # the profile's own palette is missing here (deleted, or a shared profile): bring it back from the profile
            local pal_perfil; pal_perfil="$(sed -n 's/^COLORES_ELEGIDOS=//p' "$d/irokai.conf" 2>/dev/null | head -1)"
            if [ -f "$d/paleta.json" ] && [[ "$pal_perfil" =~ ^[A-Za-z0-9_-]+$ ]] && [ "$pal_perfil" != fondo ] \
               && ! _paleta_interna "$pal_perfil" && ! paleta_ruta "$pal_perfil" >/dev/null; then
                mkdir -p "$PALETAS_USUARIO"; cp "$d/paleta.json" "$PALETAS_USUARIO/$pal_perfil.json"
            fi
            source "$CONF"; temporizador_fondo   # (a profile may bring "change colours every…")
            paleta_ruta "$(paleta_elegida)" >/dev/null 2>&1 || [ "$(paleta_elegida)" = fondo ] || { conf_set COLORES_ELEGIDOS fondo; COLORES_ELEGIDOS=fondo; }
            if [ -f "$d/colores-fijos" ]; then cp "$d/colores-fijos" "$FIJOS"; else rm -f "$FIJOS"; fi
            # light or dark, BEFORE setting the wallpaper (colours are extracted in that mode). Old profiles without the file: leave it
            case "$(cat "$d/modo-color" 2>/dev/null)" in claro) touch "$STATE/.claro" ;; oscuro) rm -f "$STATE/.claro" ;; esac
            local tipo="" ruta="" e; [ -f "$d/fondo" ] && read -r tipo ruta < "$d/fondo"   # (shared ones don't include a wallpaper)
            [ "$tipo" = fijo-local ] && [[ "$ruta" =~ ^fondo\.(jpg|png|webp)$ ]] && { tipo=fijo; ruta="$d/$ruta"; }   # wallpaper that came inside a package
            e="$(cat "$d/estilo" 2>/dev/null)"; ruta_estilo "$e" >/dev/null 2>&1 || e=""   # a look that no longer exists: use the wallpaper's
            [ -n "$e" ] && echo "$e" > "$STATE/estilo-forzado"
            if [ "$tipo" = animado ] && [ -f "$ruta" ]; then poner_animado "$ruta"
            elif [ -f "$ruta" ]; then poner_fondo "$ruta" "$e"
            else rm -f "$STATE/estilo-forzado"; aplicar_estilo "${e:-$(cat "$STATE/estilo" 2>/dev/null || echo samurai)}"; fi
            colores_fijos >/dev/null && cmd_colores bloquear "$(colores_fijos)" >/dev/null
            [ "$(paleta_elegida)" = fondo ] || plantillas_de_paleta   # a fixed palette: terminal, borders and apps too
            if [ -f "$carpeta_perfil/escritorio.json" ]; then
                if shell_vivo; then qs_ipc ajuste aplicar "$(cat "$carpeta_perfil/escritorio.json")" >/dev/null
                else python3 "$SHARE/perfil_escritorio.py" aplicar "$CFG/irokai/shell.json" "$carpeta_perfil/escritorio.json"; fi
            fi
            if [[ "$n" == _h-* ]]; then aviso "Como estaba" "Tu escritorio ha vuelto atrás" history
            else aviso "Perfil «$n»" "Tu escritorio, como lo guardaste" user-circle; fi ;;
        borrar) [ -d "$d" ] || die "No existe el perfil «$n»"; rm -rf "${d:?}"; hecho "Perfil «$n» borrado" ;;
        duplicar) local n2="${3:-}"; [[ "$n2" =~ ^[[:alnum:]][[:alnum:]\ _-]{0,30}$ ]] || die "Uso: irokai perfil duplicar <nombre> <nombre nuevo>"
                  [ -d "$d" ] || die "No existe el perfil «$n»"; [ -e "$PERFILES/$n2" ] && die "Ya existe «$n2»"
                  cp -a "$d" "$PERFILES/$n2"; hecho "«$n» copiado como «$n2»" ;;
        renombrar) local n2="${3:-}"; [[ "$n2" =~ ^[[:alnum:]][[:alnum:]\ _-]{0,30}$ ]] || die "Uso: irokai perfil renombrar <nombre> <nombre nuevo>"
                  [ -d "$d" ] || die "No existe el perfil «$n»"; [ -e "$PERFILES/$n2" ] && die "Ya existe «$n2»"
                  mv "$d" "$PERFILES/$n2"; [ "$(cat "$STATE/perfil" 2>/dev/null)" = "$n" ] && echo "$n2" > "$STATE/perfil"
                  # the automatic ones (day, night, monitor…) follow the new name
                  local k; for k in PERFIL_EXTERNA PERFIL_PORTATIL PERFIL_DIA PERFIL_NOCHE; do [ "${!k:-}" = "$n" ] && conf_set "$k" "$n2"; done
                  hecho "«$n» ahora es «$n2»" ;;
        exportar) # .irokai package: the desktop without anything personal (wallpaper folder and paths left out; the wallpaper only goes in with --fondo)
                  [ -d "$d" ] || die "No existe el perfil «$n»"
                  local dest="${3:-$HOME/$n.irokai}" t; t="$(mktemp -d)"; mkdir -p "$t/perfil"
                  python3 "$SHARE/perfil_escritorio.py" paquete "$d" "$t/perfil" "${4:-}" || { rm -rf "$t"; die "No se pudo preparar el paquete"; }
                  tar -C "$t" -czf "$dest" perfil 2>/dev/null || { rm -rf "$t"; die "No se pudo escribir en $dest"; }   # (it failed without a word and left the temporary copy)
                  rm -rf "$t"; hecho "Exportado: $dest" ;;
        importar) local f="${2:-}"; [ -f "$f" ] || die "Uso: irokai perfil importar <archivo.irokai> [nombre]"
                  local t; t="$(mktemp -d)"
                  python3 "$SHARE/perfil_escritorio.py" desempaquetar "$f" "$t" || { rm -rf "$t"; die "El archivo no es un perfil de Irokai válido"; }
                  local nn; nn="$(perfil_nombre "$t" Importado "${3:-}")"
                  perfil_recibir "$t" "$nn" "${4:-}"; nn="$PERFIL_RECIBIDO"
                  hecho "Importado como «$nn». Para ponerlo: irokai perfil poner \"$nn\"" ;;
        *) die "Uso: irokai perfil [lista | guardar | poner | borrar | duplicar | renombrar | exportar | importar | limpiar] <nombre>" ;;
    esac
}
captura_limpia() { # captura_limpia <dest.jpg>: the desktop without windows (wallpaper, bar and widgets): switch to an empty workspace briefly and back
    local dest="$1" mon ws r
    if [ -z "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then   # another compositor: the desktop knows how to change workspace there
        mon="$(monitores_json | python3 -c 'import json,sys;print([m["name"] for m in json.load(sys.stdin) if m["focused"]][0])' 2>/dev/null)" || return 1
        qs_ipc panel cerrar >/dev/null; ws="$(qs_ipc pantalla vacio)"; sleep 1.6
        grim -o "$mon" -s 0.5 -t jpeg -q 82 "$dest" 2>/dev/null; r=$?
        [ -z "$ws" ] || qs_ipc pantalla escritorio "$ws" >/dev/null
        return $r
    fi
    mon="$(hyprctl monitors -j 2>/dev/null | python3 -c 'import json,sys;print([m["name"] for m in json.load(sys.stdin) if m["focused"]][0])' 2>/dev/null)" || return 1
    ws="$(hyprctl activeworkspace -j 2>/dev/null | python3 -c 'import json,sys;print(json.load(sys.stdin)["id"])' 2>/dev/null)"
    qs_ipc panel cerrar >/dev/null
    hyprctl dispatch 'hl.dsp.focus({ workspace = "emptym" })' >/dev/null 2>&1; sleep 1.6   # (widgets show up 1.2 s after the windows are gone)
    grim -o "$mon" -s 0.5 -t jpeg -q 82 "$dest" 2>/dev/null; r=$?
    [ -n "$ws" ] && hyprctl dispatch "hl.dsp.focus({ workspace = $ws })" >/dev/null 2>&1
    return $r
}
cmd_escritorio() { # escritorio [lista | poner <id> | siguiente | anterior | azar | actual]: the ready-made desktops
    shell_vivo || die "Hace falta Irokai abierto para cambiar de escritorio"
    local r
    case "${1:-lista}" in
        lista) qs_ipc escritorio lista | while IFS=$'\t' read -r i n d p; do printf '  %-14s %-18s %s%s\n' "$i" "$n" "$d" "${p:+  ${c_g}✔${c_r}}"; done ;;
        actual) qs_ipc escritorio actual ;;
        siguiente|anterior|azar) r="$(qs_ipc escritorio "$1")" || die "El escritorio no responde"; echo "  ✔ $r" ;;
        poner) [[ "${2:-}" =~ ^[a-z0-9-]{1,40}$ ]] || die "Uso: irokai escritorio poner <id>   (mira: irokai escritorio lista)"
               r="$(qs_ipc escritorio poner "$2")"; [ "$r" = ok ] || die "No existe el escritorio «$2». Mira: irokai escritorio lista"; echo "  ✔ $2" ;;
        *) die "Uso: irokai escritorio [lista | poner <id> | siguiente | anterior | azar | actual]" ;;
    esac
}
cmd_tienda() { # tienda [lista [order] [search] | instalar <id> [--poner] | subir <profile> | megusta <id> | denunciar <id> <reason>]
    source "$SHARE/tienda.conf" 2>/dev/null
    local T="$SHARE/tienda_cliente.py" srv="${IROKAI_TIENDA:-$SERVIDOR}"
    case "${1:-lista}" in
        lista)    python3 "$T" lista "$srv" "${2:-tendencia}" "${3:-}" ;;
        instalar) [[ "${2:-}" =~ ^[a-z0-9]{6,16}$ ]] || die "Uso: irokai tienda instalar <id> [--poner]"
                  mkdir -p "$CACHE/tienda"; local f="$CACHE/tienda/$2.irokai" r n
                  python3 "$T" bajar "$srv" "$2" "$f" || die "No se pudo bajar de la tienda"
                  r="$(cmd_perfil importar "$f" "" "$2")" || die "El paquete no es un escritorio válido"
                  echo "$r"; n="$(sed -n 's/.*irokai perfil poner "\(.*\)"$/\1/p' <<< "$r")"
                  if [ "${3:-}" = --poner ] && [ -n "$n" ]; then cmd_perfil poner "$n"; fi ;;   # (an "&&" chain here answered "failed" to a plain install)
        subir)    # anonymous: a random id of this computer (state/tienda-id); everything is reviewed before it shows up
                  local n="${2:-}" d="$PERFILES/${2:-}" t desc et autor x r rc
                  [ -n "$n" ] && [ -d "$d" ] || die "Uso: irokai tienda subir <perfil>   (tus perfiles: irokai perfil lista)"
                  t="$(mktemp -d)"; cmd_perfil exportar "$n" "$t/escritorio.irokai" >/dev/null || { rm -rf "$t"; die "No se pudo preparar el escritorio"; }
                  if [ -f "${IROKAI_TIENDA_CAPTURA:-}" ]; then cp "$IROKAI_TIENDA_CAPTURA" "$t/captura.jpg"
                  else di "  " "Pongo tu escritorio sin ventanas un momento para la captura…"
                       cmd_perfil poner "$n" >/dev/null 2>&1; captura_limpia "$t/captura.jpg" || { rm -rf "$t"; die "No se pudo hacer la captura"; }
                       di "  ${c_b}" "Mira la captura antes de subirla (que no salga nada tuyo): $t/captura.jpg"
                       command -v xdg-open >/dev/null && { xdg-open "$t/captura.jpg" >/dev/null 2>&1 & }
                  fi
                  di "  " "La captura no puede llevar personajes, series, juegos ni marcas: con un fondo así no se publica."
                  if [ -t 0 ]; then
                      read -rp "  $(L "Descripción (opcional):") " desc; read -rp "  $(L "Etiquetas, con comas (p. ej. oscuro,minimal):") " et; read -rp "  $(L "Tu alias (opcional):") " autor
                      si_o_no "¿Subirlo a la tienda? Lo revisamos antes de publicarlo" || { rm -rf "$t"; di "  " "No se ha subido."; return 0; }
                  fi
                  r="$(python3 "$T" subir "$srv" "$STATE/tienda-id" "$t/escritorio.irokai" "$t/captura.jpg" "$n" "${desc:-}" "${et:-}" "${autor:-}")"; rc=$?
                  rm -rf "$t"
                  [ $rc = 0 ] && hecho "Subido. Saldrá en la tienda en cuanto lo revisemos." || die "$(python3 -c 'import json,sys;print(json.loads(sys.argv[1]).get("error","No se pudo subir"))' "$r" 2>/dev/null || echo "No se pudo subir")" ;;
        probar)   # probar <id> [seconds]: applies it and, unless you say "quedar", goes back to your previous desktop by itself
                  [[ "${2:-}" =~ ^[a-z0-9]{6,16}$ ]] || die "Uso: irokai tienda probar <id> [segundos]"
                  local seg="${3:-30}" antes="_antes-de-probar" r n
                  [[ "$seg" =~ ^[0-9]+$ ]] && [ "$seg" -ge 5 ] && [ "$seg" -le 600 ] || seg=30
                  # If you were already previewing another one, "your desktop" is still the one from BEFORE the first preview
                  # (not the one being previewed), and the previewed one is deleted
                  local estado="$STATE/.tienda-probando" previo="" mio=0
                  [ -f "$estado" ] && previo="$(sed -n 2p "$estado")"
                  if [ -z "$previo" ] || [ ! -d "$PERFILES/$antes" ]; then
                      ( cmd_perfil borrar "$antes" ) >/dev/null 2>&1; ( cmd_perfil guardar "$antes" ) >/dev/null 2>&1 || die "No se pudo guardar tu escritorio de ahora"
                      mio=1
                  fi
                  mkdir -p "$CACHE/tienda"; local f="$CACHE/tienda/$2.irokai"
                  python3 "$T" bajar "$srv" "$2" "$f" --prueba || { [ "$mio" = 1 ] && ( cmd_perfil borrar "$antes" ) >/dev/null 2>&1; die "No se pudo bajar de la tienda"; }
                  r="$(cmd_perfil importar "$f" "_probando")" || { [ "$mio" = 1 ] && ( cmd_perfil borrar "$antes" ) >/dev/null 2>&1; die "El paquete no es un escritorio válido"; }
                  n="$(sed -n 's/.*irokai perfil poner "\(.*\)"$/\1/p' <<< "$r")"
                  # id, profile and a unique token: only the timer of the LAST preview restores your desktop
                  local ficha; ficha="$2-$$-$(date +%s%N)"
                  printf '%s\n%s\n%s\n' "$2" "$n" "$ficha" > "$estado"
                  ( cmd_perfil poner "$n" ) >/dev/null 2>&1
                  [ -n "$previo" ] && [ "$previo" != "$n" ] && ( cmd_perfil borrar "$previo" ) >/dev/null 2>&1
                  aviso "Probando un escritorio de la tienda" "Vuelves al tuyo en $seg s (o «Quedármelo» en el Centro)" palette
                  ( sleep "$seg"; [ "$(sed -n 3p "$estado" 2>/dev/null)" = "$ficha" ] || exit 0
                    rm -f "$estado"; ( cmd_perfil poner "$antes" ) >/dev/null 2>&1
                    ( cmd_perfil borrar "$antes" ) >/dev/null 2>&1; ( cmd_perfil borrar "$n" ) >/dev/null 2>&1
                    aviso "De vuelta a tu escritorio" "" palette ) >/dev/null 2>&1 8>&- 9>&- &
                  echo "$!" >> "$estado"      # (if it gets cut short by logging out or rebooting, "tienda recuperar" at startup brings you back)
                  di "  " "Probándolo $seg s. Para quedártelo: irokai tienda quedar" ;;
        recuperar) # at desktop startup: a preview cut short (session ended halfway) doesn't leave you on someone else's desktop
                  local e="$STATE/.tienda-probando" pid p; [ -f "$e" ] || return 0
                  pid="$(sed -n 4p "$e")"; [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null && return 0
                  p="$(sed -n 2p "$e")"; rm -f "$e"
                  [ -d "$PERFILES/_antes-de-probar" ] && ( cmd_perfil poner "_antes-de-probar" ) >/dev/null 2>&1
                  ( cmd_perfil borrar "_antes-de-probar" ) >/dev/null 2>&1; [ -n "$p" ] && ( cmd_perfil borrar "$p" ) >/dev/null 2>&1
                  aviso "De vuelta a tu escritorio" "La prueba de la tienda se cortó al salir" palette ;;
        quedar)   [ -f "$STATE/.tienda-probando" ] || die "No estás probando ningún escritorio"
                  local id p; id="$(sed -n 1p "$STATE/.tienda-probando")"; p="$(sed -n 2p "$STATE/.tienda-probando")"
                  python3 "$T" contar "$srv" "$id" >/dev/null 2>&1 &   # (now it counts as a download)
                  rm -f "$STATE/.tienda-probando"; ( cmd_perfil borrar "_antes-de-probar" ) >/dev/null 2>&1
                  p="${p:-_probando}"
                  if [ -d "$PERFILES/$p" ]; then   # with its own name (it used to be "De la tienda 2217"), and only once
                      local nn; nn="$(perfil_nombre "$PERFILES/$p" "De la tienda")"
                      perfil_recibir "$PERFILES/$p" "$nn" "$id"; echo "$PERFIL_RECIBIDO" > "$STATE/perfil"
                  fi
                  hecho "Te lo quedas (está en tus perfiles)" ;;
        megusta|denunciar) die "Los «me gusta» y las denuncias llegarán con las cuentas de la Tienda. Mientras, avisa en el Discord: irokai comunidad" ;;
        *) die "Uso: irokai tienda [lista [tendencia|populares|nuevos] [búsqueda] | instalar <id> [--poner] | probar <id> [s] | quedar | subir <perfil> | megusta <id> | denunciar <id> <motivo>]" ;;
    esac
}
cmd_juegos() { # juegos [instalar|estado]: optional gaming pack (share/pack_juegos.sh; asks for the password)
    case "${1:-estado}" in
        instalar)
            if [ -t 0 ]; then bash "$SHARE/pack_juegos.sh" && gamemode_ini
            else   # from the Control Centre: in a terminal, so the password can be typed
                abrir_terminal --clase irokai-menu -e bash -c "bash '$SHARE/pack_juegos.sh' && '$IROKAI_HOME/bin/irokai' _gamemode-ini; echo; read -rp 'Pulsa Enter para cerrar esta ventana.' _"   # no --hold: when done it opened the user's shell (and zsh started the powerlevel10k wizard)
            fi ;;
        estado) local p; for p in steam lutris heroic gamemoded mangohud gamescope; do
                    printf "  %-10s %s\n" "$p" "$(command -v "$p" >/dev/null 2>&1 && echo "✔" || echo "—")"; done ;;
        *) die "Uso: irokai juegos [estado | instalar]" ;;
    esac
}

# ── History: snapshots of the whole desktop before each big change, to go back to any of them ──
# Each one is an internal profile "_h-<date>" (hidden from the profile list) plus a "motivo" file. The last 10 stay.
HISTORIAL_MAX=10
historial_guardar() { # historial_guardar <reason>: a snapshot (at most one every 90 s, so a burst of clicks makes one; IROKAI_PUNTO_YA: always)
    [ -n "${IROKAI_SIN_HISTORIAL:-}" ] && return 0
    [ -f "$STATE/.demo" ] && kill -0 "$(cat "$STATE/.demo")" 2>/dev/null && return 0      # "irokai demo" is passing desktops by
    local ultimo; ultimo="$(ls -d "$PERFILES"/_h-* 2>/dev/null | sort | tail -1)"
    [ -z "${IROKAI_PUNTO_YA:-}" ] && [ -n "$ultimo" ] && [ $(( $(date +%s) - $(stat -c %Y "$ultimo") )) -lt 90 ] && return 0
    local id="_h-$(date +%Y%m%d-%H%M%S)"
    ( IROKAI_SIN_VISTA=1 cmd_perfil guardar "$id" ) >/dev/null 2>&1 || return 0
    printf '%s\n' "${1:-Cambio}" > "$PERFILES/$id/motivo"
    ls -d "$PERFILES"/_h-* 2>/dev/null | sort | head -n -"$HISTORIAL_MAX" | while IFS= read -r v; do rm -rf "${v:?}"; done
}
cmd_historial() { # historial [lista | guardar [reason] | volver <id> | borrar]
    case "${1:-lista}" in
        lista) # id<TAB>reason<TAB>time, newest first
            local s v m; stat -c '%Y %n' "$PERFILES"/_h-* 2>/dev/null | sort -rk2 | while read -r s v; do
                m=""; read -r m 2>/dev/null < "$v/motivo"; printf '%s\t%s\t%(%d/%m %H:%M)T\n' "${v##*/}" "${m:-Cambio}" "$s"; done ;;
        guardar) IROKAI_SIN_HISTORIAL="" historial_guardar "${2:-Guardado a mano}"; hecho "Guardado en el historial" ;;
        volver) # "ultimo": how it was before the last change (what Ctrl+Z does in the Desktops panel)
            [ "${2:-}" = ultimo ] && { set -- volver "$(ls -d "$PERFILES"/_h-* 2>/dev/null | sort | tail -1)"; set -- volver "${2##*/}"; [ -n "$2" ] || die "El historial está vacío"; }
            [[ "${2:-}" == _h-* ]] && [ -d "$PERFILES/$2" ] || die "Uso: irokai historial volver <id | ultimo>  (mira: irokai historial lista)"
            local id="$2"; ( cmd_perfil poner "$id" ) || die "No se pudo volver" ;;
        borrar) rm -rf "${PERFILES:?}"/_h-*; hecho "Historial vacío" ;;
        *) die "Uso: irokai historial [lista | guardar [motivo] | volver <id | ultimo> | borrar]" ;;
    esac
}
