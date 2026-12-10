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
PERFIL_CLAVES="COLORES_INTENSIDAD COLORES_ACENTO ANIMACIONES RENDIMIENTO SONIDOS SONIDOS_NIVEL ESTETICA_AUTO PALETA_POR_FONDO FONDOS_SOLO_FAVORITOS"
cmd_perfil() { # perfil [lista|guardar <name>|poner <name>|borrar <name>]
    local n="${2:-}" d
    case "${1:-lista}" in
        lista) [ -d "$PERFILES" ] && for d in "$PERFILES"/*/; do [ -d "$d" ] && [[ "$(basename "$d")" != _* ]] && basename "$d"; done; return 0 ;;   # ("_…" names are internal: store previews)
        importar) ;;   # (the 2nd argument is a file, not a name)
    esac
    [ "$1" = importar ] || 
    [[ "$n" =~ ^_?[[:alnum:]][[:alnum:]\ _-]{0,30}$ ]] || die "Uso: irokai perfil guardar|poner|borrar <nombre> (letras, números, espacios, - y _)"
    d="$PERFILES/$n"
    case "$1" in
        guardar)
            mkdir -p "$d"
            cp "$USERCFG/apariencia.conf" "$d/apariencia.conf" 2>/dev/null || rm -f "$d/apariencia.conf"
            local k; for k in $PERFIL_CLAVES; do grep -m1 "^$k=" "$CONF"; done > "$d/irokai.conf"
            cat "$STATE/estilo" > "$d/estilo" 2>/dev/null
            if [ -f "$STATE/animado" ]; then echo "animado $(cat "$STATE/animado")" > "$d/fondo"; else echo "fijo $(cat "$STATE/fondo" 2>/dev/null)" > "$d/fondo"; fi
            cp "$FIJOS" "$d/colores-fijos" 2>/dev/null || rm -f "$d/colores-fijos"
            if [ -f "$STATE/.claro" ]; then echo claro > "$d/modo-color"; else echo oscuro > "$d/modo-color"; fi   # light or dark
            # the whole desktop (bar, pieces, dock, design, motion, widgets…), shareable settings only
            if shell_vivo; then qs_ipc ajuste exportar > "$d/escritorio.json"; else python3 "$SHARE/perfil_escritorio.py" exportar "$CFG/irokai/shell.json" > "$d/escritorio.json" 2>/dev/null; fi
            [ -s "$d/escritorio.json" ] || rm -f "$d/escritorio.json"
            # preview (no panels open): the focused display, small
            command -v grim >/dev/null && [ -n "${WAYLAND_DISPLAY:-}" ] && { qs_ipc panel cerrar >/dev/null; sleep 0.4
                grim -s 0.35 -t jpeg -q 80 "$d/vista.jpg" 2>/dev/null || rm -f "$d/vista.jpg"; }
            echo "  ✔ Perfil «$n» guardado" ;;
        poner)
            [ -d "$d" ] || die "No existe el perfil «$n». Mira: irokai perfil lista"
            local carpeta_perfil="$d"   # (other functions assign "d" without "local", so escritorio.json was being looked up in the looks folder)
            if [ -f "$d/apariencia.conf" ]; then cp "$d/apariencia.conf" "$USERCFG/apariencia.conf"; else rm -f "$USERCFG/apariencia.conf"; fi
            local l; while IFS= read -r l; do [[ "$l" =~ ^([A-Z_]+)=([^ #]*) ]] && conf_set "${BASH_REMATCH[1]}" "${BASH_REMATCH[2]}"; done < "$d/irokai.conf"
            source "$CONF"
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
            if [ -f "$carpeta_perfil/escritorio.json" ]; then
                if shell_vivo; then qs_ipc ajuste aplicar "$(cat "$carpeta_perfil/escritorio.json")" >/dev/null
                else python3 "$SHARE/perfil_escritorio.py" aplicar "$CFG/irokai/shell.json" "$carpeta_perfil/escritorio.json"; fi
            fi
            aviso "Perfil «$n»" "Tu escritorio, como lo guardaste" user-circle ;;
        borrar) [ -d "$d" ] || die "No existe el perfil «$n»"; rm -rf "${d:?}"; echo "  ✔ Perfil «$n» borrado" ;;
        duplicar) local n2="${3:-}"; [[ "$n2" =~ ^[[:alnum:]][[:alnum:]\ _-]{0,30}$ ]] || die "Uso: irokai perfil duplicar <nombre> <nombre nuevo>"
                  [ -d "$d" ] || die "No existe el perfil «$n»"; [ -e "$PERFILES/$n2" ] && die "Ya existe «$n2»"
                  cp -a "$d" "$PERFILES/$n2"; echo "  ✔ «$n» copiado como «$n2»" ;;
        renombrar) local n2="${3:-}"; [[ "$n2" =~ ^[[:alnum:]][[:alnum:]\ _-]{0,30}$ ]] || die "Uso: irokai perfil renombrar <nombre> <nombre nuevo>"
                  [ -d "$d" ] || die "No existe el perfil «$n»"; [ -e "$PERFILES/$n2" ] && die "Ya existe «$n2»"
                  mv "$d" "$PERFILES/$n2"; echo "  ✔ «$n» ahora es «$n2»" ;;
        exportar) # .irokai package: the desktop without anything personal (wallpaper folder and paths left out; the wallpaper only goes in with --fondo)
                  [ -d "$d" ] || die "No existe el perfil «$n»"
                  local dest="${3:-$HOME/$n.irokai}" t; t="$(mktemp -d)"; mkdir -p "$t/perfil"
                  python3 "$SHARE/perfil_escritorio.py" paquete "$d" "$t/perfil" "${4:-}" || { rm -rf "$t"; die "No se pudo preparar el paquete"; }
                  tar -C "$t" -czf "$dest" perfil && rm -rf "$t" && echo "  ✔ Exportado: $dest" ;;
        importar) local f="${2:-}"; [ -f "$f" ] || die "Uso: irokai perfil importar <archivo.irokai> [nombre]"
                  local t; t="$(mktemp -d)"
                  python3 "$SHARE/perfil_escritorio.py" desempaquetar "$f" "$t" || { rm -rf "$t"; die "El archivo no es un perfil de Irokai válido"; }
                  local nn="${3:-$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1])).get("nombre","Importado"))' "$t/ficha.json" 2>/dev/null || echo Importado)}"
                  # must be a valid name for "poner": starts with a letter or digit (or "_" for internal ones) and leaves room for " 2"
                  local pre=""; [[ "$nn" == _* ]] && pre=_
                  nn="$(python3 -c 'import sys; n = "".join(c for c in sys.argv[1] if c.isalnum() or c in " _-"); n = " ".join(n.split()).lstrip(" _-")[:24].rstrip(" _-"); print(n)' "$nn")"
                  [ -n "$nn" ] || nn=Importado; nn="$pre$nn"
                  local base="$nn" k=2; while [ -e "$PERFILES/$nn" ]; do nn="$base $k"; k=$((k + 1)); done
                  mkdir -p "$PERFILES"; mv "$t" "$PERFILES/$nn"; echo "  ✔ Importado como «$nn». Para ponerlo: irokai perfil poner \"$nn\"" ;;
        *) die "Uso: irokai perfil [lista | guardar | poner | borrar | duplicar | renombrar | exportar | importar] <nombre>" ;;
    esac
}
captura_limpia() { # captura_limpia <dest.jpg>: the desktop without windows (wallpaper, bar and widgets): switch to an empty workspace briefly and back
    local dest="$1" mon ws
    mon="$(hyprctl monitors -j 2>/dev/null | python3 -c 'import json,sys;print([m["name"] for m in json.load(sys.stdin) if m["focused"]][0])' 2>/dev/null)" || return 1
    ws="$(hyprctl activeworkspace -j 2>/dev/null | python3 -c 'import json,sys;print(json.load(sys.stdin)["id"])' 2>/dev/null)"
    qs_ipc panel cerrar >/dev/null
    hyprctl dispatch 'hl.dsp.focus({ workspace = "emptym" })' >/dev/null 2>&1; sleep 1.6   # (widgets show up 1.2 s after the windows are gone)
    grim -o "$mon" -s 0.5 -t jpeg -q 82 "$dest" 2>/dev/null; local r=$?
    [ -n "$ws" ] && hyprctl dispatch "hl.dsp.focus({ workspace = $ws })" >/dev/null 2>&1
    return $r
}
cmd_tienda() { # tienda [lista [order] [search] | instalar <id> [--poner] | subir <profile> | megusta <id> | denunciar <id> <reason>]
    source "$SHARE/tienda.conf" 2>/dev/null
    local T="$SHARE/tienda_cliente.py" srv="${IROKAI_TIENDA:-$SERVIDOR}"
    case "${1:-lista}" in
        lista)    python3 "$T" lista "$srv" "${2:-tendencia}" "${3:-}" ;;
        instalar) [[ "${2:-}" =~ ^[a-z0-9]{6,16}$ ]] || die "Uso: irokai tienda instalar <id> [--poner]"
                  mkdir -p "$CACHE/tienda"; local f="$CACHE/tienda/$2.irokai" r n
                  python3 "$T" bajar "$srv" "$2" "$f" || die "No se pudo bajar de la tienda"
                  r="$(cmd_perfil importar "$f")" || die "El paquete no es un escritorio válido"
                  echo "$r"; n="$(sed -n 's/.*Importado como «\(.*\)».*/\1/p' <<< "$r")"
                  [ "${3:-}" = --poner ] && [ -n "$n" ] && cmd_perfil poner "$n" ;;
        subir)    die "Subir a la Tienda aún no está abierto (llegará con las cuentas de la Tienda)" ;;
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
                  n="$(sed -n 's/.*Importado como «\(.*\)».*/\1/p' <<< "$r")"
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
                  echo "  Probándolo $seg s. Para quedártelo: irokai tienda quedar" ;;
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
                  p="${p:-_probando}"; local destino; destino="De la tienda $(date +%H%M)"
                  [ -e "$PERFILES/$destino" ] && destino="$destino-$(date +%S)"
                  [ -d "$PERFILES/$p" ] && mv "$PERFILES/$p" "$PERFILES/$destino"
                  echo "  ${c_g}✔${c_r} Te lo quedas (está en tus perfiles)" ;;
        megusta|denunciar) die "Los «me gusta» y las denuncias llegarán con las cuentas de la Tienda. Mientras, avisa en el Discord: irokai comunidad" ;;
        *) die "Uso: irokai tienda [lista [tendencia|populares|nuevos] [búsqueda] | instalar <id> [--poner] | probar <id> [s] | quedar | subir <perfil> | megusta <id> | denunciar <id> <motivo>]" ;;
    esac
}
cmd_juegos() { # juegos [instalar|estado]: optional gaming pack (share/pack_juegos.sh; asks for the password)
    case "${1:-estado}" in
        instalar)
            if [ -t 0 ]; then bash "$SHARE/pack_juegos.sh" && gamemode_ini
            else   # from the Control Centre: in a terminal, so the password can be typed
                kitty --class irokai-menu -e bash -c "bash '$SHARE/pack_juegos.sh' && '$IROKAI_HOME/bin/irokai' _gamemode-ini; echo; read -rp 'Pulsa Enter para cerrar esta ventana.' _"   # no --hold: when done it opened the user's shell (and zsh started the powerlevel10k wizard)
            fi ;;
        estado) local p; for p in steam lutris heroic gamemoded mangohud gamescope; do
                    printf "  %-10s %s\n" "$p" "$(command -v "$p" >/dev/null 2>&1 && echo "✔" || echo "—")"; done ;;
        *) die "Uso: irokai juegos [estado | instalar]" ;;
    esac
}
