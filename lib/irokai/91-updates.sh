# shellcheck shell=bash
# 色界 Irokai CLI module: Updates, channels, migrations between versions.
# Sourced by bin/irokai (in file-name order, which is the original order: some modules set variables at load time).
# Uses the globals set up in bin/irokai: IROKAI_HOME, SHARE, CFG, USERCFG, STATE, CACHE, CONF and the settings in irokai.conf.

cmd_actualizar() { # actualizar [irokai <zip>]: system update + check for a new Irokai version
    case "${1:-}" in
        irokai|zip) shift; actualizar_irokai "$@"; return ;;
        volver) volver_version; return ;;
        comprobar) comprobar_version_irokai; return ;;   # Irokai only: is there a new version? (installs it if the website offers it)
    esac
    [ $# -eq 0 ] || die "Uso: irokai actualizar [irokai | comprobar | volver]"   # (a typo such as "irokia" used to update the whole system)
    di "${c_b}" "Actualizando el sistema…"
    if [ "$(bash "$SHARE/distro.sh" familia)" != arch ]; then   # Fedora, Debian, openSUSE: their own tool, with no version hold
        bash "$SHARE/distro.sh" actualizar || return 1
        echo; echo "${c_b}Comprobando Irokai…${c_r}"; comprobar_version_irokai; return
    fi
    sudo -v || return 1
    # 1. Snapshot before touching anything: if something breaks, roll back from the boot menu (Limine/GRUB)
    local instantanea=no
    if tiene snapper && snapper list-configs 2>/dev/null | grep -q '^root'; then
        if sudo snapper -c root create -c number -d "Irokai: antes de actualizar"; then
            instantanea=si; hecho "Instantánea del sistema creada (puedes volver a ella desde el menú de arranque)"
        else di "  ${c_b}" "! No se pudo crear la instantánea: esta vez no habrá copia para volver atrás."; fi
    else
        di "  ${c_d}" "Sin snapper: no hay instantánea para volver atrás. En CachyOS con btrfs viene de serie."
    fi
    # 2. Is a Hyprland or Noctalia version on the way that hasn't been tested yet? Hold back its whole family
    sudo pacman -Sy || return 1
    local pend vj ret=() ign="" r
    pend="$(mktemp)"; vj="$(mktemp)"; pacman -Qu > "$pend" 2>/dev/null
    source "$SHARE/tienda.conf" 2>/dev/null
    curl -fsSL --max-time 8 "${TIENDA_URL%/}/version.json" -o "$vj" 2>/dev/null || : > "$vj"
    mapfile -t ret < <(python3 "$SHARE/actualizar_seguro.py" "$pend" "$SHARE/compatibilidad.conf" "$vj")
    rm -f "$pend" "$vj"
    if [ -n "${ret[0]:-}" ]; then
        local l; for l in "${ret[@]:1}"; do echo "  ${c_b}! $l${c_r}"; done
        ! si_o_no "¿Actualizar todo MENOS eso (recomendado, Irokai seguirá funcionando)?" s || ign="--ignore=${ret[0]}"
    fi
    if ! sudo pacman -Su ${ign:+"$ign"}; then
        # holding back only part of it can clash with another package that already needs the new version, and pacman aborts
        if [ -n "$ign" ]; then
            di "  ${c_b}" "! No se puede actualizar el resto sin ${ret[0]//,/ }: otro paquete ya necesita su versión nueva."
            if [ "$instantanea" = si ]; then r="$(L "¿Actualizar todo igualmente? (hay una instantánea para volver atrás desde el arranque)")"
            else r="$(L "¿Actualizar todo igualmente? ATENCIÓN: no hay instantánea, si algo se rompe no podrás volver atrás")"; fi
            si_o_no "$r" && { ign=""; sudo pacman -Su || return 1; } || { di "  " "No se ha actualizado nada. Vuelve a probar en unos días, y hasta entonces no instales paquetes sueltos."; return 1; }
        else return 1; fi
    fi
    { tiene paru && paru -Sua ${ign:+"$ign"}; true; }
    [ -n "$ign" ] && di "  " "Retenido hasta que Irokai lo certifique: ${ret[0]//,/ }. Vuelve a ejecutar «irokai actualizar» más adelante."
    tiene spicetify && pgrep -x spotify >/dev/null || spicetify backup apply -n >/dev/null 2>&1
    local rotas; rotas="$(bibliotecas_rotas)"
    if [ -n "$rotas" ]; then
        di "  ${c_b}" "! NO cierres sesión todavía: el escritorio no arrancaría. Falta:"; echo "$rotas" | sed 's/^/    /'
        di "    " "Actualiza todo con «sudo pacman -Syu» o vuelve a la instantánea desde el menú de arranque."
    else hecho "Sistema al día"; fi
    sonido estilo
    echo; echo "${c_b}Comprobando Irokai…${c_r}"; comprobar_version_irokai
    echo; cmd_diagnostico --breve || true
}
json_actualizacion() { # JSON for the version to offer depending on the channel: stable → version.json; beta (testers) → the newer
    # of version.json and beta.json, so testers also get regular releases
    source "$SHARE/tienda.conf" 2>/dev/null
    local e b; e="$(curl -fsSL --max-time "${1:-8}" "${TIENDA_URL%/}/version.json" 2>/dev/null)" || return 1
    if [ "$(canal_efectivo)" = beta ] && b="$(curl -fsSL --max-time "${1:-8}" "${TIENDA_URL%/}/beta.json" 2>/dev/null)"; then
        local vb ve; vb="$(echo "$b" | python3 -c 'import sys,json;print(json.load(sys.stdin)["version"])' 2>/dev/null)"
        ve="$(echo "$e" | python3 -c 'import sys,json;print(json.load(sys.stdin)["version"])' 2>/dev/null)"
        [ -n "$vb" ] && version_mayor "$vb" "${ve:-0}" && { echo "$b"; return 0; }
    fi
    echo "$e"
}
canal_efectivo() { # beta if chosen with "irokai canal beta" (2.x testers are moved to beta in migrar_libre)
    echo "${CANAL:-estable}"
}
cmd_canal() { # canal [estable|beta]: on beta, new versions arrive earlier for testing
    case "${1:-}" in
        estable|beta) conf_set CANAL "$1"; CANAL="$1"
            [ "$1" = beta ] && hecho "Canal beta: recibirás las versiones de prueba antes que nadie. Si algo falla: «irokai soporte»." \
                            || hecho "Canal estable: solo versiones ya probadas por los testers." ;;
        "") di "" "Canal de actualizaciones: $(canal_efectivo)"; [ -n "${CANAL:-}" ] || di "  " "Lo elige Irokai solo"; di "  " "Cambiarlo: irokai canal estable|beta" ;;
        *) die "Uso: irokai canal [estable|beta]" ;;
    esac
}
comprobar_version_irokai() { # checks the website for a new version (only reads the public version.json)
    source "$SHARE/tienda.conf" 2>/dev/null
    local j v actual; actual="$(cat "$IROKAI_HOME/VERSION" 2>/dev/null)"
    j="$(json_actualizacion 8)" || { di "  " "No se pudo comprobar (sin internet o web caída)."; return 0; }
    v="$(echo "$j" | python3 -c 'import sys,json;print(json.load(sys.stdin)["version"])' 2>/dev/null)"
    if [ -n "$v" ] && version_mayor "$v" "$actual"; then
        di "  ${c_g}" "Hay una versión nueva: $v (tienes $actual)"
        echo "$j" | python3 -c 'import sys,json;[print("   · "+n) for n in json.load(sys.stdin).get("notas",[])]' 2>/dev/null
        # Direct download if the website offers one ("zip" in version.json). The zip is only installed if it carries the author's signature
        local url; url="$(echo "$j" | python3 -c 'import sys,json;print(json.load(sys.stdin).get("zip",""))' 2>/dev/null)"
        if repo_publico; then
            ! si_o_no "¿Instalarla ahora? (si algo falla se vuelve sola a la $actual)" s || actualizar_git
            return
        fi
        if [ -n "$url" ] && [ ! -d "$IROKAI_HOME/.git" ]; then
            local z codigo
            url="${url//\{version\}/$v}"; url="${url//\{clave\}/}"; url="${url//\{instancia\}/}"   # (the last two: version.json from 2.x)
            if si_o_no "¿Descargar e instalar la $v ahora? (si algo falla se vuelve sola a la $actual)" s; then
                z="$(mktemp -d)/irokai-$v.zip"
                codigo="$(curl -sSL --max-time 120 -o "$z" -w '%{http_code}' "$url" 2>/dev/null)"
                if [ "$codigo" = 200 ]; then actualizar_irokai "$z"; rm -rf "${z%/*}"; return
                elif [ -s "$z" ] && [ "${codigo:0:1}" = 4 ]; then echo "  ✘ $(head -c 300 "$z")"; rm -rf "${z%/*}"   # the server explains why
                else di "  " "No se pudo descargar ahora mismo. Inténtalo más tarde o bájala de la web de Irokai."; rm -rf "${z%/*}"; fi
            fi
        fi
        di "  " "Descárgala de la web de Irokai y ejecuta: irokai actualizar irokai ~/Descargas/irokai-$v.zip"
    else hecho "Irokai $actual es la última versión"; fi
}
repo_publico() { # is this copy a clone of the public Irokai repo? (development copies point at another repo: use git by hand there)
    [ -d "$IROKAI_HOME/.git" ] || return 1
    local u; u="$(git -C "$IROKAI_HOME" remote get-url origin 2>/dev/null)" || return 1
    [[ "${u%.git}" =~ [/:]danitechIA/irokai$ ]]
}
actualizar_git() { # copy installed with "git clone": pull the new version with git and roll back automatically if it fails
    local antes actual nueva d="$HOME/.local/share/irokai/versiones"
    tiene git || die "Falta git: $(como_instalar git)"
    [ -z "$(git -C "$IROKAI_HOME" status --porcelain --untracked-files=no 2>/dev/null)" ] \
        || die "Has cambiado archivos de Irokai en $IROKAI_HOME: guárdalos (git stash) o descártalos antes de actualizar."
    antes="$(git -C "$IROKAI_HOME" rev-parse HEAD)"; actual="$(cat "$IROKAI_HOME/VERSION")"
    git -C "$IROKAI_HOME" fetch -q origin || die "No se pudo descargar (sin internet o GitHub caído). Inténtalo más tarde."
    git -C "$IROKAI_HOME" merge -q --ff-only '@{u}' 2>/dev/null \
        || die "Tu copia se ha separado de la oficial (commits propios): actualízala con git a mano."
    [ "$(git -C "$IROKAI_HOME" rev-parse HEAD)" = "$antes" ] && { hecho "Irokai $actual es la última versión"; return 0; }
    nueva="$(cat "$IROKAI_HOME/VERSION")"
    mkdir -p "$d"; echo "$antes $actual" >> "$d/git"          # for "irokai actualizar volver"
    local antes_ok=1; ( cd / && "$IROKAI_HOME/bin/irokai" diagnostico --breve ) >/dev/null 2>&1 || antes_ok=""
    "$IROKAI_HOME/bin/irokai" _post-actualizar "$actual" || true
    if "$IROKAI_HOME/bin/irokai" diagnostico --breve || [ -z "$antes_ok" ]; then
        hecho "Irokai actualizado a $nueva. Si algo va mal: «irokai actualizar volver» (vuelve a la $actual)"
        sonido estilo; return 0
    fi
    di "  ${c_a}" "La versión nueva da problemas que antes no había."
    { : </dev/tty; } 2>/dev/null && { si_o_no "¿Volver a la $actual?" s < /dev/tty || return 1; }
    volver_git
}
volver_git() { # back to the commit before the last git update (each "volver" goes one step further back)
    local d="$HOME/.local/share/irokai/versiones/git" c v actual; actual="$(cat "$IROKAI_HOME/VERSION")"
    [ -s "$d" ] || die "No hay ninguna actualización anterior a la que volver"
    read -r c v < <(tail -1 "$d"); sed -i '$d' "$d"
    git -C "$IROKAI_HOME" cat-file -e "$c^{commit}" 2>/dev/null || die "No se encuentra la versión $v en la copia"
    git -C "$IROKAI_HOME" reset -q --hard "$c" || die "No se pudo volver a la $v"
    "$IROKAI_HOME/bin/irokai" _post-actualizar "$actual" || true
    hecho "Vuelta a Irokai $v (tenías la $actual). La próxima «irokai actualizar» vuelve a traer la nueva."
}
actualizar_irokai() { # installs a new version from its zip: checks the signature, keeps a backup and rolls back if it fails
    local zip="${1:-}" sig tmp nueva actual copia
    repo_publico && [ -z "$zip" ] && { actualizar_git; return; }
    [ -z "$zip" ] && zip="$(ls -t "$(xdg-user-dir DOWNLOAD 2>/dev/null || echo "$HOME/Descargas")"/irokai-*.zip 2>/dev/null | head -1)"
    [ -f "$zip" ] || die "Uso: irokai actualizar irokai <irokai-X.Y.Z.zip> (descárgalo de la web de Irokai)"
    [ -d "$IROKAI_HOME/.git" ] && die "Esta copia es un repositorio git (equipo de desarrollo): actualízala con git, no con el zip."
    source "$SHARE/tienda.conf" 2>/dev/null
    tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' RETURN
    python3 -m zipfile -e "$zip" "$tmp" || die "El zip está dañado"
    chmod +x "$tmp/irokai/bin/"* "$tmp/irokai/"*.sh 2>/dev/null      # zip doesn't keep the executable bit
    [ -f "$tmp/irokai/VERSION" ] && [ -f "$tmp/irokai/bin/irokai" ] || die "Ese zip no es de Irokai"
    # author's signature: nothing gets installed without it
    sig="$tmp/irokai/FIRMA"; [ -f "$sig" ] || die "El zip no está firmado: descárgalo de nuevo de la web de Irokai"
    ( cd "$tmp/irokai" && find . -type f ! -name FIRMA | LC_ALL=C sort | xargs -d '\n' sha256sum ) > "$tmp/lista"
    base64 -d "$sig" > "$tmp/firma.bin" 2>/dev/null && \
        openssl pkeyutl -verify -pubin -inkey "$SHARE/licencia.pub" -rawin -in "$tmp/lista" -sigfile "$tmp/firma.bin" >/dev/null 2>&1 \
        || die "La firma no coincide: el zip no es oficial o está modificado. No se ha instalado nada."
    nueva="$(cat "$tmp/irokai/VERSION")"; actual="$(cat "$IROKAI_HOME/VERSION")"
    version_mayor "$nueva" "$actual" || { [ "${2:-}" = --forzar ] || die "Ya tienes $actual (el zip es $nueva). Para instalarlo igualmente: irokai actualizar irokai \"$zip\" --forzar"; }
    local antes_ok=1; cmd_diagnostico --breve >/dev/null 2>&1 || antes_ok=""     # were there problems before updating?
    copia="$HOME/.local/share/irokai/versiones/$actual"; mkdir -p "${copia%/*}"; rm -rf "$copia"
    cp -a "$IROKAI_HOME" "$copia" || die "No se pudo guardar la copia de la versión actual"
    di "  " "Copia de la $actual en $copia"
    ls "${copia%/*}" | sort -V | head -n -3 | while read -r c; do rm -rf "${copia%/*}/${c:?}"; done   # keep only the last 3
    # replace Irokai's files (your settings in ~/.config/irokai stay untouched)
    # --checksum: compare by content. Zip stores timestamps with 2 s precision, so a changed file with the same
    # size and timestamp (VERSION, say) was skipped
    if rsync -a --checksum --delete "$tmp/irokai/" "$IROKAI_HOME/" 2>/dev/null || { rm -rf "${IROKAI_HOME:?}"/* && cp -a "$tmp/irokai/." "$IROKAI_HOME/"; }; then
        "$IROKAI_HOME/bin/irokai" _post-actualizar "$actual" || true
        # only blame the new version if everything was fine before and isn't now
        if "$IROKAI_HOME/bin/irokai" diagnostico --breve || [ -z "$antes_ok" ]; then
            hecho "Irokai actualizado a $nueva. Si algo va mal: «irokai actualizar volver» (vuelve a la $actual)"
            sonido estilo; return 0
        fi
        di "  ${c_a}" "La versión nueva da problemas que antes no había."
        { : </dev/tty; } 2>/dev/null && { si_o_no "¿Volver a la $actual?" s < /dev/tty || return 1; }
    fi
    rsync -a --checksum --delete "$copia/" "$IROKAI_HOME/" 2>/dev/null || { rm -rf "${IROKAI_HOME:?}"/* && cp -a "$copia/." "$IROKAI_HOME/"; }
    "$IROKAI_HOME/bin/irokai" _post-actualizar "$nueva" || true
    die "Se ha vuelto a la $actual. Manda «irokai soporte» para que lo revisemos."
}
volver_version() { # go back to the version saved before the last update
    local d="$HOME/.local/share/irokai/versiones" v actual; actual="$(cat "$IROKAI_HOME/VERSION")"
    repo_publico && { volver_git; return; }
    [ -d "$IROKAI_HOME/.git" ] && die "Esta copia es un repositorio git: usa git."
    # the highest one BELOW the current version, so each "volver" goes one step further back
    local c; for c in $(ls "$d" 2>/dev/null | sort -Vr); do version_mayor "$actual" "$c" && { v="$c"; break; }; done
    [ -n "$v" ] || die "No hay versiones guardadas anteriores a la $actual"
    rsync -a --checksum --delete "$d/$v/" "$IROKAI_HOME/" 2>/dev/null || { rm -rf "${IROKAI_HOME:?}"/* && cp -a "$d/$v/." "$IROKAI_HOME/"; }
    if [ "${v%%.*}" -lt 3 ] 2>/dev/null && [ "${actual%%.*}" -ge 3 ] 2>/dev/null; then   # from Irokai 3 to Irokai 2: Noctalia comes back
        # including one Quickshell restarted after a crash (no longer named "qs -c irokai"), or there'd be two bars
        timeout 2 qs -c irokai ipc call ajuste guardarTodo >/dev/null 2>&1      # (what was still waiting to be written)
        pkill -f "^qs -c irokai" 2>/dev/null; qs kill -c irokai >/dev/null 2>&1; sleep 0.3
        [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ] && aparte "$IROKAI_HOME/bin/irokai" _noctalia
        # 2.x won't start without its licence file: put it back (the server accepts any key now)
        [ -f "$LICENCIA_2X" ] && [ ! -f "$USERCFG/licencia" ] && cp -p "$LICENCIA_2X" "$USERCFG/licencia"
    fi
    "$IROKAI_HOME/bin/irokai" _post-actualizar "$actual" || true
    hecho "Vuelta a Irokai $v (tenías la $actual)"
}
hypr_env() { # hypr_env <VAR>: value of a variable in the running Hyprland's environment (empty if not running)
    local p; p="$(pgrep -x Hyprland | head -1)"; [ -n "$p" ] && [ -r "/proc/$p/environ" ] || return 0
    tr '\0' '\n' < "/proc/$p/environ" | sed -n "s/^$1=//p"
}
paru_sin_revision() { # paru shows each PKGBUILD diff in a pager (less) and waits for "q": the bar's updater
    # closed the window first, and VS Code, Spotify… updates were left half done.
    # paru uses EITHER its own file or the system one, so start from /etc/paru.conf to keep its options.
    tiene paru || return 0
    local u="$CFG/paru/paru.conf"
    grep -qsE '^\s*SkipReview' "$u" && return 0
    mkdir -p "$CFG/paru"
    [ -f "$u" ] || { [ -f /etc/paru.conf ] && cp /etc/paru.conf "$u" || printf '[options]\n' > "$u"; }
    if grep -qE '^\s*\[options\]' "$u"; then sed -i '0,/^\s*\[options\]/s//[options]\n# Irokai: sin parar en la revisión del PKGBUILD\nSkipReview/' "$u"
    else printf '[options]\n# Irokai: sin parar en la revisión del PKGBUILD\nSkipReview\n' >> "$u"; fi
}
plugin_vigia_fuera() { # Irokai 3 has no Noctalia plugin: turn off its watchdog (it loaded this script every ~70 s for nothing)
    # even without going through the migration (e.g. switching versions with irokai-version)
    tiene systemctl || return 0
    systemctl --user is-enabled -q irokai-plugin.timer 2>/dev/null && systemctl --user disable --now irokai-plugin.timer >/dev/null 2>&1
    gpu_servicio_fuera
    return 0
}
gpu_servicio_fuera() { # the Intel GPU meter is no longer an always-on service (the desktop starts it when the system monitor is visible)
    tiene systemctl || return 0
    local f="$CFG/systemd/user/irokai-gpu.service"
    [ -f "$f" ] || return 0
    systemctl --user disable --now irokai-gpu.service >/dev/null 2>&1; rm -f "$f"; systemctl --user daemon-reload >/dev/null 2>&1
    return 0
}
fuentes_irokai() { # Irokai's own fonts (share/fuentes, OFL/Apache licensed)
    local d="${XDG_DATA_HOME:-$HOME/.local/share}/fonts/irokai" f cambio=""
    mkdir -p "$d"
    for f in "$SHARE"/fuentes/*.ttf "$SHARE"/fuentes/*-OFL.txt "$SHARE"/fuentes/*-LICENSE.txt; do
        [ -f "$f" ] || continue
        cmp -s "$f" "$d/${f##*/}" || { cp -f "$f" "$d/"; cambio=1; }
    done
    [ -z "$cambio" ] || { fc-cache -f "$d" >/dev/null 2>&1 || true; FUENTES_NUEVAS=1; }
}
LICENCIA_2X="$HOME/.local/share/irokai/copias/licencia-2.x"
mpv_capturas() { # mpv screenshots go to the system's own pictures folder: on an English system they went to a made-up ~/Imágenes
    local f="$CFG/mpv/mpv.conf" d; d="$(xdg-user-dir PICTURES 2>/dev/null)"
    # only our own line, untouched; and only if that folder is really another one (without it, xdg-user-dir answers $HOME)
    [ -n "$d" ] && [ "$d" != "$HOME" ] && [ "$d" != "$HOME/Imágenes" ] && grep -qsxF 'screenshot-directory=~/Imágenes/Capturas' "$f" || return 0
    local t; t="$(d="$d" awk '$0 == "screenshot-directory=~/Imágenes/Capturas" { $0 = "screenshot-directory=" ENVIRON["d"] "/Capturas" } { print }' "$f")" && [ -n "$t" ] && printf '%s\n' "$t" > "$f"
}

migrar_libre() { # Irokai is free: the 2.x licence file leaves the config (kept aside only so "irokai volver" can go back to 2.x)
    if [ -f "$USERCFG/licencia" ]; then
        # 2.x testers ("probador" licence) keep getting betas
        grep -qs '^TIPO="probador"' "$USERCFG/licencia" && [ -z "${CANAL:-}" ] && conf_set CANAL beta
        mkdir -p "${LICENCIA_2X%/*}"; mv -f "$USERCFG/licencia" "$LICENCIA_2X"; chmod 600 "$LICENCIA_2X"
    fi
    rm -f "$STATE/licencia-vista" "$STATE/licencia-anulada" "$STATE/licencia-hasta"
    # Noctalia's "Irokai Escritorio" plugin (the 2.x widgets) is unregistered: in 3 the widgets are drawn by Irokai Shell
    command -v noctalia >/dev/null && pgrep -x noctalia >/dev/null && command noctalia msg plugins disable irokai/escritorio >/dev/null 2>&1
    return 0
}
migrar_3() { # 2.x → 3.0: from Noctalia to Irokai Shell, carrying over the dock, the city and whatever else can be. Noctalia stays installed.
    mkdir -p "$HOME/.local/share/irokai/copias"
    ( cd "$CFG" && tar czf "$HOME/.local/share/irokai/copias/antes-de-3.0-$(date +%F-%H%M).tgz" --ignore-failed-read noctalia irokai hypr 2>/dev/null ) || true
    tar czf "$HOME/.local/share/irokai/copias/noctalia-estado-$(date +%F-%H%M).tgz" -C "${XDG_STATE_HOME:-$HOME/.local/state}" noctalia 2>/dev/null || true
    mkdir -p "$CFG/quickshell" "$CFG/irokai"; ln -sfn "$IROKAI_HOME/shell" "$CFG/quickshell/irokai"
    [ -f "$CFG/irokai/shell.json" ] || IROKAI_HOME="$IROKAI_HOME" python3 - "$NOCT_AJUSTES" "$CFG/noctalia/config.toml" "$CFG/irokai/shell.json" "$STATE" <<'PY' 2>/dev/null || true
import json, os, sys, tomllib
ajustes, conf, salida, estado = sys.argv[1:]
def leer(p):
    try: return tomllib.load(open(p, "rb"))
    except Exception: return {}
s, c = leer(ajustes), leer(conf)
r = {"efectos": "auto"}
fijadas = (s.get("dock") or {}).get("pinned") or (c.get("dock") or {}).get("pinned")
if fijadas: r["dockFijados"] = [x.replace("com.microsoft.VSCode", "code") for x in fijadas]
loc = s.get("location") or {}
if loc.get("address") and not loc.get("auto_locate"): r["ciudad"] = loc["address"]
r["dockAutoOcultar"] = bool((c.get("dock") or {}).get("auto_hide", True))
try:   # their Noctalia widgets, in the same place and with their options (share/widgets_noctalia.py)
    sys.path.insert(0, os.path.join(os.environ.get("IROKAI_HOME", ""), "share"))
    import widgets_noctalia
    w = widgets_noctalia.importar(s)
    if w: r["widgets"] = w
except Exception:
    pass
t = salida + ".tmp"; json.dump(r, open(t, "w"), indent=1); os.replace(t, salida)
PY
    # the wallpaper Noctalia was showing moves to Irokai Shell
    local f; f="$(command noctalia msg wallpaper-get 2>/dev/null)"; [ -n "$f" ] && [ -f "$f" ] && \
        printf '{"todas": "%s", "pantallas": {}}\n' "$f" > "$STATE/fondo-pantallas.json"
    ( python3 "$SHARE/plantillas_apps.py" descargar >/dev/null 2>&1 & )
    systemctl --user disable --now irokai-plugin.timer >/dev/null 2>&1 || true   # it watched the Noctalia plugin: no longer needed
    if [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ] && [ -z "${IROKAI_SIN_RECARGA:-}" ]; then
        pkill -x noctalia 2>/dev/null; sleep 0.5
        aparte "$IROKAI_HOME/bin/irokai" _escritorio
    fi
    hecho "Irokai 3: escritorio propio en marcha. Si algo no te convence: «irokai volver» (copia en ~/.local/share/irokai/copias)"
}

post_actualizar() { # run by the NEW version after it's installed ($1 = previous version). Migrations go here.
    local antes="${1:-0}"
    chmod +x "$IROKAI_HOME/bin/"* "$IROKAI_HOME/"*.sh 2>/dev/null
    rm -f "$STATE/.actualizacion"; echo 0 > "$STATE/actualizaciones"   # already updated: no card in the Centre or icon in the bar
    version_mayor 3.0.0 "$antes" && migrar_3                       # 3.0: from Noctalia to Irokai Shell
    migrar_libre                                                   # free 3.0: no licence and no Noctalia plugin
    env_integrada                                                  # uwsm/env GPU block up to date
    escribir_ajustes_hypr 2>/dev/null; gpu_pantallas; hyprctl reload >/dev/null 2>&1
    # no Noctalia plugin to watch; without this, the timer migrar_3 turns off came back every minute
    systemctl --user disable --now irokai-plugin.timer >/dev/null 2>&1 || true
    gpu_servicio_fuera                                             # the desktop starts the GPU meter when it's needed
    rm -rf "${CACHE:?}/tarjetas"                                   # Noctalia picker cards (~160 MB), no longer used
    lanzadores_irokai                                              # Irokai's entries in the app launcher
    fuentes_irokai                                                 # fonts for the "Día" clock (Irokai Display and free fonts)
    # Irokai's own wallpapers, in the background (some seconds): the brand ones (色界) for installs that predate them, and 3.2's in
    # place of the older ones
    ( { [ -d "$WALLS/irokai" ] || nice python3 "$SHARE/originales/generar.py" "$WALLS" --solo irokai --sin-animados; renovar_originales; } >/dev/null 2>&1 8>&- 9>&- & )
    paru_sin_revision                                              # paru doesn't stop to show the PKGBUILD
    apps_ligeras si                                                # VS Code/Discord/kitty launchers on the desktop's GPU
    [ -f "$STATE/animado" ] && ( cmd_animado restaurar ) >/dev/null 2>&1   # (a "die" inside would stop the remaining migrations)
    [ -f "$USERCFG/atajos.json" ] && ( cmd_atajos generar ) >/dev/null 2>&1; [ -f "$USERCFG/ventanas.json" ] && ( cmd_reglas generar ) >/dev/null 2>&1   # your keybinds, rewritten with this version's actions
    # niri, sway, labwc and Wayfire: their Irokai keys, as in this version (niri and Wayfire notice by themselves)
    python3 "$SHARE/compositores.py" al-dia >/dev/null 2>&1; [ -z "${SWAYSOCK:-}" ] || swaymsg reload >/dev/null 2>&1
    [ -z "${LABWC_PID:-}" ] || labwc --reconfigure >/dev/null 2>&1
    local nc="$CFG/noctalia/config.toml"
    # matching apps: colour template for each installed app and a watcher for new ones
    [ -f "$nc" ] && python3 "$SHARE/apps_color.py" activar "$nc" >/dev/null 2>&1
    mpv_capturas                                                   # video screenshots, in your pictures folder
    gamemode_ini                                                   # automatic game mode with GameMode
    mkdir -p "$CFG/systemd/user" && cp "$SHARE/systemd/irokai-apps.path" "$SHARE/systemd/irokai-apps.service" "$CFG/systemd/user/" \
        && systemctl --user daemon-reload 2>/dev/null && systemctl --user enable --now irokai-apps.path >/dev/null 2>&1
    # Japanese input enabled on an earlier version wasn't in autostart (irokai-japones didn't recognise the desktop line)
    local au="$CFG/hypr/config/autostart.lua"
    grep -qs "XMODIFIERS=@im=fcitx" "$CFG/uwsm/env" && ! grep -qs fcitx5 "$au" && command -v fcitx5 >/dev/null \
        && "$IROKAI_HOME/bin/irokai-japones" --solo-arranque >/dev/null 2>&1
    # monitor events go through a single handler: drop the old "pantallas restaurar" ones from monitors.lua
    sed -i '/hl.on("monitor.\(removed\|added\)", *function() hl.exec_cmd("~\/.local\/bin\/pantallas restaurar") end)/d' "$CFG/hypr/config/monitors.lua" 2>/dev/null
    [ -x "$IROKAI_HOME/bin/pantallas" ] && SILENCIO=1 "$IROKAI_HOME/bin/pantallas" restaurar >/dev/null 2>&1   # regenerate the displays file
    # Irokai runs from ~/.local/share/irokai/programa, not from the folder it was unpacked in (if the user deleted
    # that folder, Hyprland lost its config). Copy it there and repoint every symlink.
    local prog="$HOME/.local/share/irokai/programa"
    if [ ! -d "$IROKAI_HOME/.git" ] && [ "$IROKAI_HOME" != "$prog" ] && [ -f "$IROKAI_HOME/VERSION" ]; then
        mkdir -p "$prog" && rsync -a --delete "$IROKAI_HOME/" "$prog/" 2>/dev/null || { rm -rf "${prog:?}"/* && cp -a "$IROKAI_HOME/." "$prog/"; }
        local l dest
        while IFS= read -r -d '' l; do
            dest="$(readlink "$l")"; [[ "$dest" == "$IROKAI_HOME/"* ]] && ln -sfn "$prog/${dest#"$IROKAI_HOME"/}" "$l"
        done < <(find "$HOME/.local/bin" "$CFG" "$HOME/.local/share/applications" -maxdepth 4 -type l -print0 2>/dev/null)
        grep -rlsF "$IROKAI_HOME/" "$CFG/systemd/user" "$CFG/hypr" 2>/dev/null | xargs -r sed -i "s|$IROKAI_HOME/|$prog/|g"
        systemctl --user daemon-reload 2>/dev/null
    fi
    [ -f "$STATE/.horario-shell" ] || temporizador_fondo   # wallpaper by time of day without systemd: whoever already had it on
    # 3.1: with no keyboard set in the system (Debian), the installer wrote "(unset)" and Hyprland showed an error bar
    grep -qs 'kb_layout = "(unset)' "$CFG/hypr/config/inputs.lua" && { local tec; tec="$(source "$SHARE/distro.sh"; distro_teclado)"; tec="${tec:-us}"
        case "$tec" in us*) ;; *) tec="$tec,us" ;; esac; sed -i "s/kb_layout = \"(unset)[^\"]*\"/kb_layout = \"$tec\"/" "$CFG/hypr/config/inputs.lua"; }
    # Per-version migrations, e.g.:  version_mayor 2.1.0 "$antes" && { …changes for anyone coming from before 2.1.0…; }
    return 0
}
aviso_actualizacion() { # is there a new Irokai version? Card in the Centre, icon in the bar and a notice
    # (at startup every time until it's installed; in the periodic checks, only the first time a version appears)
    source "$SHARE/tienda.conf" 2>/dev/null
    local j v actual antes; actual="$(cat "$IROKAI_HOME/VERSION" 2>/dev/null)"
    j="$(json_actualizacion 10)" || return 0       # offline: nothing
    contar_usuario
    v="$(echo "$j" | python3 -c 'import sys,json;print(json.load(sys.stdin)["version"])' 2>/dev/null)"
    if [ -n "$v" ] && version_mayor "$v" "$actual"; then
        antes="$(cat "$STATE/.actualizacion" 2>/dev/null)"
        echo "$v" > "$STATE/.actualizacion"; echo 1 > "$STATE/actualizaciones"
        [ "${1:-}" = periodica ] && [ "$antes" = "$v" ] && return 0
        # shown even with a panel open (aviso() stays quiet then, and this reminder at login was lost)
        local t="Irokai $v disponible" c="Abre el Centro (Super+M) y pulsa «Actualizar ahora» · tienes la $actual"
        if declare -F qs_ipc >/dev/null && qs_ipc aviso mostrar "$t" "$c" download >/dev/null 2>&1; then :; else AVISO_S=12 aviso "$t" "$c" download; fi
    else
        rm -f "$STATE/.actualizacion"; echo 0 > "$STATE/actualizaciones"
    fi
}
