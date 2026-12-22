# shellcheck shell=bash
# 色界 Irokai CLI module: Repair, diagnostics and support.
# Sourced by bin/irokai (in file-name order, which is the original order: some modules set variables at load time).
# Uses the globals set up in bin/irokai: IROKAI_HOME, SHARE, CFG, USERCFG, STATE, CACHE, CONF and the settings in irokai.conf.

cmd_reparar() { # reparar [completo] [--si]: "something broke", put things back the way Irokai sets them, without reinstalling the system
    if [ "${1:-}" = completo ]; then
        # = install again without packages: Hyprland templates, Noctalia, terminal… Your wallpapers aren't touched.
        # install.sh backs up the config first; here Noctalia's settings (settings.toml) are backed up as well
        [ -f "$IROKAI_HOME/install.sh" ] || die "No encuentro el instalador en $IROKAI_HOME"
        if [ "${2:-}" != --si ]; then
            di "" "Esto devuelve TODA la configuración de Irokai a como queda al instalar (barra, widgets, atajos, terminal)."
            di "" "Antes se guarda una copia. Tus fondos y estéticas propias no se tocan."
            si_o_no "¿Seguir?" || { di "" "Cancelado."; return 0; }
        fi
        local copia="$HOME/.local/share/irokai/copias/noctalia-ajustes-$(date +%Y%m%d-%H%M%S).toml"
        mkdir -p "${copia%/*}"; [ -f "$NOCT_AJUSTES" ] && cp "$NOCT_AJUSTES" "$copia" && hecho "Ajustes de Irokai 2 (Noctalia) guardados en $copia"
        ( cd "$IROKAI_HOME" && bash ./install.sh --sin-paquetes --si ) || die "La reparación completa no terminó bien: «irokai soporte» crea un informe para pedir ayuda"
        return 0
    fi
    # Light repair: whatever tends to break, without touching what the user changed on purpose
    di "${c_b}" "色界 Reparando Irokai…"
    local BIN="$HOME/.local/bin" HC="$CFG/hypr/config" c
    mkdir -p "$BIN" "$HC" "$CFG/fish/conf.d"
    for c in irokai fondo estilo menu animado fondo-animado; do ln -sfn "$IROKAI_HOME/bin/irokai" "$BIN/$c"; done
    ln -sfn "$IROKAI_HOME/bin/pantallas" "$BIN/pantallas"
    ln -sfn "$IROKAI_HOME/config/hypr/irokai.lua" "$HC/irokai.lua"
    ln -sfn "$IROKAI_HOME/config/hypr/irokai-atajos.lua" "$HC/irokai-atajos.lua"
    ln -sfn "$IROKAI_HOME/config/fish/irokai.fish" "$CFG/fish/conf.d/irokai.fish"
    hecho "Comandos y enlaces de Hyprland y fish"
    grep -q 'require("config.irokai")' "$CFG/hypr/hyprland.lua" 2>/dev/null || di "  " "! hyprland.lua no carga Irokai: usa «irokai reparar completo»"
    # terminal and greeting: if they're no longer Irokai's, put them back (the user's copy is kept as .antes-de-reparar)
    local par o dst
    for par in "starship.toml:starship.toml" "kitty/kitty.conf:kitty/kitty.conf" "fastfetch/config.jsonc:fastfetch/config.jsonc"; do
        o="${par%%:*}"; dst="$CFG/${par#*:}"
        if [ ! -f "$dst" ] || ! grep -q "palettes.irokai\|おかえり\|themes/noctalia.conf" "$dst"; then
            mkdir -p "${dst%/*}"; [ -f "$dst" ] && cp "$dst" "$dst.antes-de-reparar"; cp "$IROKAI_HOME/config/$o" "$dst"; hecho "Repuesto: ${par#*:}"
        fi
    done
    [ -f "$CFG/noctalia/config.toml" ] || { mkdir -p "$CFG/noctalia"; cp "$IROKAI_HOME/config/noctalia/config.toml" "$CFG/noctalia/config.toml"; hecho "Configuración de respaldo (Noctalia) repuesta"; }
    # the desktop is Irokai Shell; plain setsid would bypass the function above, start the real Noctalia and show two bars
    if [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ] && ! shell_vivo; then
        aparte "$IROKAI_HOME/bin/irokai" _escritorio; sleep 2; hecho "El escritorio no estaba en marcha: arrancado"
    fi
    # don't reload the plugin if it's already loaded: the Centre that asked for the repair would close halfway
    IROKAI_SIN_RECARGA=1 post_actualizar "$(cat "$IROKAI_HOME/VERSION" 2>/dev/null)" >/dev/null 2>&1   # Hyprland settings, services, hooks
    hecho "Plugin, ajustes de Hyprland, servicios y colores"
    local e; e="$(cat "$STATE/estilo" 2>/dev/null || echo samurai)"; aplicar_estilo "$e" >/dev/null 2>&1
    hyprctl reload >/dev/null 2>&1
    echo; cmd_diagnostico --breve
    echo; di "${c_d}" "¿Sigue fallando? «irokai reparar completo» lo deja como recién instalado (con copia antes)."
}
cmd_diagnostico() { # checks what matters and says what's wrong and how to fix it · --breve: problems only
    local breve="" n_ok=0 n_av=0 n_mal=0 x y
    [ "${1:-}" = --breve ] && breve=1
    bien()  { n_ok=$((n_ok + 1)); [ -n "$breve" ] || hecho "$1"; }
    ojo()   { n_av=$((n_av + 1)); echo "  ${c_b}!${c_r} $(L "$1")"; [ -z "${2:-}" ] || echo "    ${c_d}→ $(L "$2")${c_r}"; }
    mal()   { n_mal=$((n_mal + 1)); echo "  ${c_a}✘${c_r} $(L "$1")"; [ -z "${2:-}" ] || echo "    ${c_d}→ $(L "$2")${c_r}"; }
    [ -n "$breve" ] || echo "${c_b}色界 Irokai $(cat "$IROKAI_HOME/VERSION" 2>/dev/null) · $(L "diagnóstico")${c_r}"
    source "$SHARE/compatibilidad.conf" 2>/dev/null

    # Hyprland
    if pgrep -x Hyprland >/dev/null; then
        x="$(hyprctl version -j 2>/dev/null | python3 -c 'import sys,json;print(json.load(sys.stdin)["tag"].lstrip("v"))' 2>/dev/null)"
        y="$(hyprctl configerrors 2>/dev/null | grep -v '^\s*$')"
        if [ -n "$y" ]; then mal "Hyprland $x tiene errores de configuración:" "$(echo "$y" | head -3 | tr '\n' ' ') · si empezó tras actualizar, escribe a soporte con «irokai soporte»"
        else bien "Hyprland $x sin errores de configuración"; fi
        [ -n "$x" ] && [ -n "$HYPRLAND_PROBADO" ] && version_mayor "$x" "$HYPRLAND_PROBADO" && \
            ojo "Hyprland $x es más nuevo que el probado con esta versión de Irokai ($HYPRLAND_PROBADO)" "si algo falla: «irokai actualizar» (puede haber versión nueva de Irokai) o vuelve atrás con Restauración (Super+M)"
    elif compositor_vivo; then bien "Compositor: ${XDG_CURRENT_DESKTOP:-otro} (experimental)"
    else mal "Hyprland no está en marcha" "Irokai necesita una sesión de Hyprland, niri, sway, labwc o Wayfire"; fi

    # Irokai Shell
    if shell_vivo; then
        x="$(qs --version 2>/dev/null | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' | head -1)"
        bien "Irokai Shell en marcha (Quickshell ${x:-})"
        [ -n "$x" ] && [ -n "${QUICKSHELL_PROBADO:-}" ] && version_mayor "$x" "$QUICKSHELL_PROBADO" && \
            ojo "Quickshell $x es más nuevo que el probado ($QUICKSHELL_PROBADO)" "si algo del escritorio falla: «irokai actualizar»"
        local qlog; qlog="/run/user/$(id -u)/quickshell/by-id/$(qs list -c irokai 2>/dev/null | sed -n 's/^Instance \(.*\):$/\1/p' | head -1)/log.log"
        local nerr; nerr="$(grep -c -E ' ERROR|TypeError|ReferenceError' "$qlog" 2>/dev/null)"
        # Quickshell built against a different Qt (Arch bumps Qt before rebuilding it): it can hang on restart
        local qtc qts; qtc="$(qt_de_quickshell)"; qts="$(pacman -Q qt6-base 2>/dev/null | awk '{print $2}' | cut -d- -f1)"
        if [ -n "$qtc" ] && [ -n "$qts" ] && [ "$qtc" != "$qts" ]; then
            ojo "Quickshell está compilado para Qt $qtc y tienes Qt $qts: el escritorio podría colgarse" \
                "se arregla solo cuando llegue el Quickshell recompilado («irokai actualizar» en unos días); si se cuelga: «irokai volver»"
        fi
        [ "${nerr:-0}" -gt 0 ] && ojo "El escritorio ha anotado $nerr errores" "«irokai soporte» los manda con el informe"
        pgrep -x noctalia >/dev/null && ojo "Noctalia también está en marcha (dos barras)" "pkill -x noctalia"
        # only today's crashes (the log keeps other days too)
        local caidas; caidas="$(grep -c "^$(date +%F) .*se cerró" "$STATE/escritorio.log" 2>/dev/null)"
        if [ "${caidas:-0}" -gt 0 ]; then
            ojo "El escritorio se ha reiniciado solo hoy ($caidas $([ "$caidas" = 1 ] && echo vez || echo veces))" "«irokai soporte» manda el registro (~/.local/state/irokai/escritorio.log)"
        fi
    else mal "Irokai Shell no está en marcha" "ábrelo con: irokai _escritorio &"; fi
    tiene matugen || ojo "Falta matugen (colores del fondo exactos)" "$(bash "$SHARE/distro.sh" orden matugen) (si tu distro no lo trae, Irokai usa su propio cálculo)"

    # Desktop GPU: never draw on one and display through the other
    local en dev aq c n card otras=""; read -r en dev <<< "$(gpu_escritorio)"
    pgrep -x Hyprland >/dev/null || ! compositor_vivo || en=ajeno   # another compositor picks the GPU itself
    aq="$(hypr_env AQ_DRM_DEVICES)"
    case "$en" in
        unica) bien "Una sola gráfica: el escritorio va en ella" ;;
        sinelegir) ojo "La sesión no se inició con uwsm: la gráfica del escritorio la elige Hyprland" "en la pantalla de inicio elige «Hyprland (uwsm)»; así Irokai usa la integrada y la dedicada duerme" ;;
        intel|nvidia|dedicada)
            if [ -z "$aq" ]; then ojo "La sesión no se inició con uwsm: la gráfica del escritorio la elige Hyprland" "en la pantalla de inicio elige «Hyprland (uwsm)»"
            # (freshly installed: nothing is decided until the next login)
            elif [ -z "$dev" ]; then ojo "La gráfica del escritorio se decide al entrar en la sesión" "cierra sesión y vuelve a entrar una vez"
            elif [ "${aq%%:*}" = "$dev" ]; then bien "Escritorio en la $([ "$en" = intel ] && echo integrada || echo dedicada) ($dev)"
            else mal "Hyprland no usa la gráfica prevista ($dev; usa «${aq:-la que elige él}»)" "cierra sesión y vuelve a entrar; si sigue: irokai escritorio-gpu auto"; fi
            for c in /sys/class/drm/card*-*; do
                [ "$(cat "$c/status" 2>/dev/null)" = connected ] || continue
                n="${c##*/}"; card="/dev/dri/${n%%-*}"
                [ "$card" = "$dev" ] || otras="$otras ${n#*-}"
            done
            if [ "$en" != intel ] && [ -n "$otras" ]; then
                local mons; mons="$(hyprctl monitors -j 2>/dev/null)"
                for n in $otras; do [[ "$mons" == *"\"name\": \"$n\""* ]] && \
                    mal "La pantalla $n está en otra gráfica y encendida: la CPU copia cada fotograma" "irokai _gpu-pantallas (o cierra sesión y entra)"; done
            fi ;;
    esac
    [ -f "$STATE/nv-fallo" ] && ojo "La gráfica dedicada falló al iniciar y se usa la integrada" "reintenta con: irokai escritorio-gpu auto"
    if [ "$en" = intel ]; then          # the dedicated GPU must be able to sleep
        local nvdev="" p
        for c in /sys/bus/pci/devices/*; do [ "$(cat "$c/vendor" 2>/dev/null)" = 0x10de ] && [ "$(cat "$c/class")" = 0x030000 ] && nvdev="$c"; done
        if [ -n "$nvdev" ]; then
            p="$(fuser /dev/nvidia0 2>/dev/null | tr -s ' ' '\n' | grep -E '^[0-9]+$' | while read -r x; do ps -o comm= -p "$x"; done | grep -vxE 'Hyprland' | sort -u | tr '\n' ' ')"
            if [ "$(cat "$nvdev/power/runtime_status" 2>/dev/null)" = suspended ]; then bien "La NVIDIA duerme (solo se despierta para juegos)"
            elif [ -n "$p" ]; then ojo "La NVIDIA está despierta por: $p" "normal si es un juego; si no, cierra esa app"
            elif grep -qs 'Runtime D3 status: *Disabled' /proc/driver/nvidia/gpus/*/power; then
                ojo "La NVIDIA no puede dormirse: su controlador tiene desactivado el apagado automático (gasta batería)" \
                    "echo 'options nvidia NVreg_DynamicPowerManagement=0x02' | sudo tee /etc/modprobe.d/irokai-nvidia-energia.conf && $(bash "$SHARE/distro.sh" orden-arranque), y reinicia"
            elif fuser /dev/nvidia0 2>/dev/null | tr -s ' ' '\n' | grep -qx "$(pgrep -x Hyprland | head -1)"; then
                ojo "Hyprland tiene abierta la NVIDIA y no la deja dormir (gasta batería)" "se arregla al cerrar sesión y volver a entrar"
            else ojo "La NVIDIA está despierta sin apps que la usen" "suele dormirse sola en unos segundos"; fi
        fi
    fi
    # System monitor: the Intel GPU meter needs a capability that pacman drops when updating intel-gpu-tools
    if [ -x /usr/bin/intel_gpu_top ] && lspci 2>/dev/null | grep -iE 'vga|3d' | grep -qi intel && \
       ! getcap /usr/bin/intel_gpu_top 2>/dev/null | grep -q cap_perfmon; then
        ojo "El monitor del sistema no puede medir la GPU Intel (le falta un permiso)" "sudo setcap cap_perfmon=ep /usr/bin/intel_gpu_top"
    fi

    # Animated wallpaper
    if [ -f "$STATE/animado" ]; then
        x="$(pgrep -a mpvpaper | head -1)"
        if [ -z "$x" ] && [ "$(cat "$STATE/modo" 2>/dev/null || echo normal)" != normal ]; then bien "Fondo animado en pausa (modo $(cat "$STATE/modo"))"
        elif [ -z "$x" ]; then mal "El fondo animado no se está reproduciendo" "irokai animado restaurar"
        else
            y="$(render_escritorio)"
            if escritorio_nvidia || [[ "$x" == *"vaapi-device=$y"* ]]; then bien "Fondo animado decodificado en la gráfica del escritorio"
            else mal "El fondo animado se decodifica en otra gráfica (copias por la CPU)" "irokai animado restaurar"; fi
        fi
    fi

    # Wallpaper colours
    x="$(cat "$STATE/estilo" 2>/dev/null)"
    if [ -n "$x" ]; then bien "Estética activa: $x"; else ojo "No hay estética aplicada" "elige un fondo (Super+N) o: irokai estilo"; fi

    # Required programs
    local falta=""; for x in $(tiene Hyprland && echo hyprctl) qs kitty fish python3 ffmpeg magick $([[ "$(bash "$SHARE/distro.sh" familia)" =~ ^(arch|suse)$ ]] && echo mpvpaper) wf-recorder; do tiene "$x" || falta="$falta $x"; done
    if [ -n "$falta" ]; then mal "Faltan programas:$falta" "$(bash "$SHARE/distro.sh" orden $falta)"; else bien "Programas necesarios instalados"; fi

    # Contract with Hyprland and Noctalia: do they still offer everything Irokai uses?
    if x="$(python3 "$SHARE/contrato.py" --breve 2>&1)"; then bien "Hyprland y Quickshell ofrecen todo lo que usa Irokai"
    else mal "Algo ha cambiado en Hyprland o en las piezas del escritorio:" "$(echo "$x" | grep '✘' | head -3 | sed 's/^ *✘ //' | tr '\n' ';') · escribe a soporte con «irokai soporte»"; fi

    # Rollback after an update (read-only: enabling it needs sudo and is the user's call)
    case "$(vuelta_atras)" in
        si) bien "Vuelta atrás: cada actualización deja una instantánea en el menú de arranque" ;;
        sin-menu) ojo "Las instantáneas de antes de actualizar no salen en el menú de arranque" "sudo systemctl enable --now limine-snapper-sync (guía: «Si una actualización rompe algo»)" ;;
        sin-instantaneas) ojo "No se guarda una instantánea antes de actualizar" "sudo pacman -S snap-pac limine-snapper-sync && sudo systemctl enable --now limine-snapper-sync" ;;
    esac

    local rotas; rotas="$(bibliotecas_rotas)"; [ -z "$rotas" ] || ojo "Faltan bibliotecas: ${rotas//$'\n'/, }" "no cierres sesión; $(bash "$SHARE/distro.sh" orden-actualizar)"
    # Disk and services
    x="$(df --output=avail -BG / | tail -1 | tr -dc 0-9)"
    if [ "${x:-99}" -lt 5 ]; then ojo "Quedan ${x} GB libres" "irokai limpiar"; else bien "Espacio libre: ${x} GB"; fi
    local caidos; caidos="$(systemctl --user --failed --plain --no-legend 'irokai-*' 2>/dev/null | awk '{print $1}' | tr '\n' ' ')"
    [ -z "$caidos" ] || ojo "Servicios de Irokai parados por un fallo: $caidos" "irokai reparar; si vuelve a pasar, irokai soporte"

    echo
    if [ "$n_mal" -gt 0 ]; then di "  ${c_a}" "Problemas: $n_mal · avisos: $n_av"; di "  " "¿No se arregla? «irokai soporte» prepara un informe para enviarlo."
    elif [ "$n_av" -gt 0 ]; then di "  ${c_g}" "Todo funciona · avisos: $n_av"
    else hecho "Todo bien"; fi
    [ "$n_mal" -eq 0 ]
}
cmd_soporte() { # support report: diagnostics + versions, no personal data; copied to the clipboard
    source "$SHARE/tienda.conf" 2>/dev/null
    local f="$HOME/irokai-soporte.txt" u="$USER" h; h="$(hostname 2>/dev/null || cat /etc/hostname)"
    {
        echo "Irokai $(cat "$IROKAI_HOME/VERSION" 2>/dev/null) · informe de soporte · $(date '+%Y-%m-%d %H:%M')"
        echo "Sistema: $(. /etc/os-release; echo "$PRETTY_NAME") · kernel $(uname -r)"
        # (outside Hyprland its version came out empty, with no clue about which compositor it was)
        if [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then echo "Hyprland: $(hyprctl version -j 2>/dev/null | python3 -c 'import sys,json;print(json.load(sys.stdin)["tag"])' 2>/dev/null)"
        else echo "Compositor: ${XDG_CURRENT_DESKTOP:-otro}"; fi
        echo "Escritorio: Irokai Shell · Quickshell $(qs --version 2>/dev/null | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' | head -1) · $(shell_vivo && echo en marcha || echo PARADO)"
        echo "Gráficas:"; for c in /sys/bus/pci/devices/*; do case "$(cat "$c/class" 2>/dev/null)" in 0x03*) echo "  ${c##*/} $(gpu_nombre "$c")" ;; esac; done
        tiene nvidia-smi && [ "$(gpu_escritorio | cut -d' ' -f1)" != intel ] && echo "Driver NVIDIA: $(nvidia-smi --query-gpu=driver_version --format=csv,noheader 2>/dev/null)"
        pacman -Q nvidia-open-dkms nvidia-dkms nvidia-utils mesa mpvpaper 2>/dev/null | sed 's/^/  /'
        echo "Pantallas:"; monitores_json | python3 -c '
import json, sys
for m in json.load(sys.stdin):
    hz = "@%.0f" % m["refreshRate"] if m.get("refreshRate") else ""
    print("  %s %sx%s%s · escala %s" % (m.get("name", "?"), m.get("width", "?"), m.get("height", "?"), hz, m.get("scale", 1)))' 2>/dev/null
        echo "Modo gráfica: $(cat "$USERCFG/escritorio-gpu" 2>/dev/null || echo auto) · ahora: $(gpu_escritorio)"
        echo; echo "── Diagnóstico ──"; IDIOMA=es cmd_diagnostico 2>&1 | sed 's/\x1b\[[0-9;]*m//g'
        echo; echo "── Errores recientes del escritorio (Irokai Shell) ──"
        # this session's Quickshell log (user paths replaced with ~)
        l="$(ls -t /run/user/$(id -u)/quickshell/by-id/*/log.qslog 2>/dev/null | head -1)"
        [ -n "$l" ] && qs log "$l" 2>/dev/null | grep -E "ERROR|WARN|TypeError|ReferenceError" | grep -v notifications | sed "s|$HOME|~|g" | tail -20
        [ -f "$STATE/escritorio.log" ] && { echo "── Reinicios del escritorio ──"; tail -10 "$STATE/escritorio.log"; }
    } | python3 -c '
import re, sys
# user and host names removed as whole, literal words (with sed, a user called "al" mangled the whole
# text, and a hostname with dots, which are wildcards there, could hide other things)
t = sys.stdin.read().replace(sys.argv[3], "~")
for nombre, cambio in ((sys.argv[1], "usuario"), (sys.argv[2], "equipo")):
    if not nombre: continue
    n = re.escape(nombre)
    if len(nombre) >= 4: t = re.sub(r"(?<![\w-])" + n + r"(?![\w-])", cambio, t)
    else: t = re.sub(r"(?<=/home/)" + n + r"\b|\b" + n + r"(?=@)|(?<=@)" + n + r"\b", cambio, t)   # short names ("al"): only where they identify someone
sys.stdout.write(t)' "$u" "$h" "$HOME" > "$f"
    wl-copy < "$f" 2>/dev/null && local cop=" $(L "(copiado al portapapeles)")"
    hecho "Informe en $f${cop:-}. No incluye tu nombre de usuario ni el del equipo."
    # send it as a ticket to Irokai support (no copy and paste). Without a terminal or internet: by email
    local x email asunto mensaje r
    if [ -t 0 ] && [ -n "${SERVIDOR:-}" ]; then
        if si_o_no "¿Enviarlo ahora al soporte de Irokai?" s; then
            read -rp "  $(L "Tu email (para contestarte):") " email
            read -rp "  $(L "¿Qué pasa? (una frase):") " asunto
            read -rp "  $(L "Cuéntalo con más detalle (desde cuándo, qué hiciste antes…):") " mensaje
            r="$(python3 - "$email" "$asunto" "$mensaje" "$f" "" "$(cat "$IROKAI_HOME/VERSION" 2>/dev/null)" <<'PY' | curl -s --max-time 20 -H 'Content-Type: application/json' -d @- "${SERVIDOR%/}/soporte"
import json, sys
email, asunto, mensaje, informe, licencia, version = sys.argv[1:]
print(json.dumps({"email": email, "asunto": asunto, "mensaje": mensaje, "informe": open(informe).read(), "licencia": licencia, "version": version}))
PY
)"
            if [[ "$r" == *'"ok":true'* ]]; then hecho "Enviado (ticket #$(echo "$r" | grep -oE '[0-9]+' | tail -1)). Te contestaremos a $email."; return 0
            else echo "  ✘ $(echo "$r" | python3 -c 'import sys,json;print(json.load(sys.stdin).get("error","No se pudo enviar"))' 2>/dev/null || L "No se pudo enviar")"; fi
        fi
    fi
    di "  " "Envíalo a ${SOPORTE:-soporte} contando qué pasa y desde cuándo."
}

qt_de_quickshell() { # the Qt version Quickshell was built against (it's written inside the binary)
    local b; b="$(command -v quickshell || command -v qs)" || return 0
    tr -c '[:print:]' '\n' < "$(readlink -f "$b")" 2>/dev/null | grep -m1 -xE '6\.[0-9]+\.[0-9]+'
}
bibliotecas_rotas() { # is Hyprland or Noctalia missing a library? one missing library per line (would show up at the next login)
    local b; for b in Hyprland quickshell noctalia; do tiene "$b" && ldd "$(readlink -f "$(command -v "$b")")" 2>/dev/null | awk -v b="$b" '/not found/{print b ": " $1}'; done
}
