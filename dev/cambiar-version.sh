#!/bin/bash
# Cambia el escritorio del PC de desarrollo entre Irokai 3 (Quickshell) e Irokai 2 (Noctalia).
# Uso:  irokai-version 3 | 2 | estado | actualizar
# Solo para el PC de desarrollo; no va en el zip (dev/).
#
# Irokai 3 NO se ejecuta desde la carpeta del repo (ahí se trabaja y puede estar a medias): se usa una copia del último
# commit que pasa la comprobación de QML, en ~/.local/share/irokai-dev/v3. «irokai-version actualizar» la renueva.
# Aguanta cambios repetidos y rápidos: un candado impide dos cambios a la vez, y se espera a que el escritorio de antes
# se haya cerrado del todo (incluido el «irokai _noctalia || noctalia» del autostart, que si no relanzaba Noctalia).
set -u
P="$HOME/Proyectos"; V2="$P/irokai"; REPO3="$P/irokai-shell"
D3="$HOME/.local/share/irokai-dev/v3"
# Donde lo deja el instalador (install.sh, «irokai reparar»): si algo reinstala, los enlaces acaban aquí y el CLI usaba
# una copia vieja (01/12/2026: «irokai» → programa/ del commit de antes, «de ? a 3 (0 enlaces)» y los arreglos no llegaban)
PROG="$HOME/.local/share/irokai/programa"
LOG="$HOME/.local/state/irokai/cambiar-version.log"
mkdir -p "$(dirname "$LOG")" "$(dirname "$D3")"
log() { echo "$(date '+%F %T') $*" >> "$LOG"; }

actual() { case "$(readlink "$HOME/.local/bin/irokai")" in "$D3"/*|"$REPO3"/*) echo 3 ;; "$V2"/*) echo 2 ;;
                "$PROG"/*) case "$(cat "$PROG/VERSION" 2>/dev/null)" in 3*) echo "3 (instalada)" ;; *) echo "2 (instalada)" ;; esac ;; *) echo "?" ;; esac; }
# se pregunta a Quickshell: si el shell se cayó y Quickshell lo relanzó solo, el proceso ya no se llama «qs -c irokai» y
# antes no se veía (ni se paraba): el despliegue creía que no arrancaba y volvía atrás (auditoría de robustez, 05/12/2026)
# Lanza algo que debe sobrevivir a quien lo pide (el escritorio): en su propio scope de systemd. Con setsid a secas se
# quedaba en el grupo de la terminal que lo lanzó y, si esa terminal moría (systemd-oomd la mató el 05/12/2026), se
# llevaba el escritorio entero (auditoría de robustez).
aparte() { if command -v systemd-run >/dev/null 2>&1 && systemctl --user show-environment >/dev/null 2>&1; then
               ( systemd-run --user --scope --quiet --collect -- "$@" >/dev/null 2>&1 < /dev/null 9>&- & )
           else ( setsid "$@" >/dev/null 2>&1 < /dev/null 9>&- & ); fi; }
qs_vivo() { pgrep -f '^qs -c irokai' >/dev/null || qs list -c irokai 2>/dev/null | grep -q '^Instance'; }
noct_viva() { pgrep -x noctalia >/dev/null; }

# Copia de Irokai 3 desde el último commit; solo se cambia si la nueva pasa la comprobación de QML
preparar_v3() {
    local nuevo="$D3.nuevo" rev
    rev="$(git -C "$REPO3" rev-parse --short HEAD)" || { echo "✘ No se puede leer el repo de Irokai 3"; return 1; }
    if [ -f "$D3/.commit" ] && [ "$(cat "$D3/.commit")" = "$rev" ]; then return 0; fi
    rm -rf "$nuevo"; mkdir -p "$nuevo"
    git -C "$REPO3" archive HEAD | tar -x -C "$nuevo" || { echo "✘ No se pudo copiar Irokai 3"; return 1; }
    if ! bash "$nuevo/dev/ci/qml.sh" > "$nuevo/.qml.log" 2>&1; then
        echo "✘ El último commit de Irokai 3 ($rev) tiene errores de QML: sigues con la copia anterior"; sed -n '1,5p' "$nuevo/.qml.log"
        rm -rf "$nuevo"; log "commit $rev rechazado (QML)"; [ -d "$D3" ]; return
    fi
    echo "$rev" > "$nuevo/.commit"
    # la copia anterior se guarda: si la nueva no arranca, se vuelve a ella sola
    rm -rf "$D3.anterior"; [ -d "$D3" ] && mv "$D3" "$D3.anterior"; mv "$nuevo" "$D3"
    log "copia de Irokai 3 al commit $rev"; echo "✔ Irokai 3 al día (commit $rev)"
}

# Para TODO escritorio en marcha y espera a que se cierre (si no, el siguiente arranca con el otro aún vivo)
parar_todo() {
    timeout 2 qs -c irokai ipc call ajuste guardarTodo >/dev/null 2>&1     # lo que aún esperaba para guardarse
    pkill -f 'irokai _noctalia \|\| noctalia' 2>/dev/null     # el lanzador del autostart (su «|| noctalia» la relanzaba)
    pkill -f 'irokai _noctalia' 2>/dev/null; pkill -f 'irokai _escritorio' 2>/dev/null
    pkill -f '^qs -c irokai' 2>/dev/null; qs kill -c irokai >/dev/null 2>&1; pkill -x noctalia 2>/dev/null
    # hijos huérfanos de escritorios de antes (versiones viejas no los mataban)
    pkill -f "^/usr/bin/dbus-monitor --system type='signal',interface='org.freedesktop.login1.Manager'" 2>/dev/null; pkill -f '^/usr/bin/nmcli monitor$' 2>/dev/null
    local i; for i in $(seq 50); do qs_vivo || noct_viva || return 0; sleep 0.1; done
    pkill -9 -f '^qs -c irokai' 2>/dev/null; pkill -9 -x noctalia 2>/dev/null; sleep 0.3
}

enlazar() { # enlazar <desde> <hacia>: los enlaces que apuntan a <desde> pasan al mismo archivo dentro de <hacia>
    local desde="$1" hacia="$2" l dest nuevo n=0
    while IFS= read -r l; do
        [ "$(basename "$l")" = irokai-version ] && continue   # este mismo script se queda siempre en el repo
        dest="$(readlink "$l")"; nuevo="$hacia${dest#"$desde"}"
        [ -e "$nuevo" ] && ln -sfn "$nuevo" "$l" && n=$((n + 1))
    done < <(find "$HOME/.local/bin" "$HOME/.config/hypr" "$HOME/.config/fish" "$HOME/.config/quickshell" -maxdepth 3 -type l -lname "$desde/*" 2>/dev/null)
    echo "$n"
}

case "${1:-estado}" in
    estado|"")
        echo "Ahora usas Irokai $(actual) ($(qs_vivo && echo 'Quickshell en marcha' || (noct_viva && echo 'Noctalia en marcha' || echo 'ningún escritorio en marcha')))"
        [ -f "$D3/.commit" ] && echo "Copia de Irokai 3: commit $(cat "$D3/.commit") (repo: $(git -C "$REPO3" rev-parse --short HEAD))"
        echo "Cambiar:  irokai-version 3  ·  irokai-version 2  ·  irokai-version actualizar (Irokai 3 al último commit)"; exit 0 ;;
    2|3|actualizar) ;;
    *) echo "Uso: irokai-version 3 | 2 | estado | actualizar"; exit 1 ;;
esac

# Un solo cambio a la vez (pulsarlo varias veces seguidas no lo mezcla)
exec 9>"${XDG_RUNTIME_DIR:-/tmp}/irokai-version.lock"
flock -n 9 || { echo "Ya se está cambiando de versión: espera un momento."; exit 1; }

objetivo="$1"; [ "$1" = actualizar ] && objetivo=3
# Con la pantalla bloqueada no se reinicia el escritorio (es también la pantalla de bloqueo)
if [ "$(qs -c irokai ipc call sesion estado 2>/dev/null)" = bloqueada ]; then
    [ "$objetivo" = 3 ] && preparar_v3
    echo "La pantalla está bloqueada: el cambio se hará cuando la desbloquees y lo vuelvas a pedir."; exit 1
fi
if [ "$objetivo" = 3 ]; then preparar_v3 || exit 1; fi

ant="$(actual)"
# Enlaces: de donde estén (repo de la 2, repo de la 3 o copia de la 3) a la versión elegida
if [ "$objetivo" = 3 ]; then n=$(( $(enlazar "$V2" "$D3") + $(enlazar "$REPO3" "$D3") + $(enlazar "$PROG" "$D3") ))
else n=$(( $(enlazar "$D3" "$V2") + $(enlazar "$REPO3" "$V2") + $(enlazar "$PROG" "$V2") )); fi
[ "$objetivo" = 3 ] && ln -sfn "$D3/shell" "$HOME/.config/quickshell/irokai"
log "de $ant a $objetivo ($n enlaces)"

parar_todo
hyprctl reload >/dev/null 2>&1
aparte "$HOME/.local/bin/irokai" _noctalia   # (9>&-) sin el candado: sus hijos lo heredaban y bloqueaban los cambios

# Comprobar que arrancó EL QUE TOCA y solo ese
for i in $(seq 60); do
    if [ "$objetivo" = 3 ]; then qs_vivo && ! noct_viva && break; else noct_viva && ! qs_vivo && break; fi
    sleep 0.1
done
sleep 1.5   # (que no se caiga nada más arrancar)
if [ "$objetivo" = 3 ]; then
    if qs_vivo && ! noct_viva; then echo "✔ Irokai 3 (Quickshell) en marcha"; log "ok 3"
    elif [ -d "$D3.anterior" ]; then
        # la copia nueva no arranca: se vuelve a la anterior (que sí funcionaba) y se dice por qué
        err="$(grep -hE 'caused by' "$(ls -td /run/user/$(id -u)/quickshell/by-id/*/ | head -1)log.log" 2>/dev/null | tail -1 | sed 's/.*caused by //')"
        log "fallo 3 con $(cat "$D3/.commit" 2>/dev/null): ${err:-?} → vuelta a la copia anterior"
        echo "✘ El commit $(cat "$D3/.commit" 2>/dev/null) no arranca: ${err:-error desconocido}"
        rm -rf "$D3.roto"; mv "$D3" "$D3.roto"; mv "$D3.anterior" "$D3"
        parar_todo; aparte "$HOME/.local/bin/irokai" _noctalia; sleep 3
        qs_vivo && echo "  ✔ Vuelto a la copia anterior (commit $(cat "$D3/.commit")): tu escritorio sigue funcionando" || echo "  ✘ La anterior tampoco arranca: irokai-version 2"
        exit 1
    else echo "✘ Irokai 3 no arrancó bien (Noctalia de respaldo: $(noct_viva && echo sí || echo no)). Mira ~/.local/state/irokai/escritorio.log"
         log "fallo 3"; exit 1; fi
else
    if noct_viva && ! qs_vivo; then echo "✔ Irokai 2 (Noctalia) en marcha"; log "ok 2"
    else echo "✘ Noctalia no arrancó bien: cierra sesión y vuelve a entrar"; log "fallo 2"; exit 1; fi
fi
echo "  Al reiniciar sigue en esta versión. Para volver: irokai-version $([ "$objetivo" = 3 ] && echo 2 || echo 3)"
