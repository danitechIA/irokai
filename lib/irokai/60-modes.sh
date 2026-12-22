# shellcheck shell=bash
# 色界 Irokai CLI module: Performance levels, GPU handling, game / power-saving modes, displays.
# Sourced by bin/irokai (in file-name order, which is the original order: some modules set variables at load time).
# Uses the globals set up in bin/irokai: IROKAI_HOME, SHARE, CFG, USERCFG, STATE, CACHE, CONF and the settings in irokai.conf.

# ─────────────────────────────────── modes (game / power saving) ───────────────────────────────────
GPU_VARS="__NV_PRIME_RENDER_OFFLOAD=1 __NV_PRIME_RENDER_OFFLOAD_PROVIDER=NVIDIA-G0 __GLX_VENDOR_LIBRARY_NAME=nvidia __VK_LAYER_NV_optimus=NVIDIA_only"
APPS_LIGERAS="kitty"   # stay on the Intel GPU even with "NVIDIA for everything": they gain nothing and every frame would be copied
APPS_CHROMIUM="com.microsoft.VSCode:code code:code visual-studio-code:code vesktop:vesktop"   # launcher:binary · Electron/Chromium apps probe EVERY GPU at startup and wake up the NVIDIA card
SIN_NVIDIA="env -u __NV_PRIME_RENDER_OFFLOAD -u __NV_PRIME_RENDER_OFFLOAD_PROVIDER -u __GLX_VENDOR_LIBRARY_NAME -u __VK_LAYER_NV_optimus"
solo_integrada_env() { # SIN_NVIDIA, plus EGL and Vulkan only see non-NVIDIA GPUs (so starting the app doesn't wake the card)
    local e="$SIN_NVIDIA" icd=() f
    [ -f /usr/share/glvnd/egl_vendor.d/50_mesa.json ] && e+=" __EGL_VENDOR_LIBRARY_FILENAMES=/usr/share/glvnd/egl_vendor.d/50_mesa.json"
    for f in /usr/share/vulkan/icd.d/*.json; do [[ "$f" == *nvidia* ]] || icd+=("$f"); done
    [ ${#icd[@]} -gt 0 ] && { local j; j="$(IFS=:; echo "${icd[*]}")"; e+=" VK_DRIVER_FILES=$j VK_ICD_FILENAMES=$j"; }
    echo "$e"
}
vscode_plantilla_desviar() { # Noctalia would write VS Code's theme again after Irokai does (and VS Code recomputes it all on every
    # write), so its copy goes to the cache and only Irokai writes the real theme, once per change.
    local t="$NOCTALIA_TPL/vscode/template.toml"
    [ -f "$t" ] && grep -q 'NoctaliaTheme-color-theme.json' "$t" && \
        sed -i -E 's|^output_path = "~/\.vscode/extensions/noctalia\.noctaliatheme[^"]*"|output_path = "~/.cache/irokai/vscode-noctalia.json"|' "$t"
    return 0
}
lanzador_del_sistema() { # lanzador_del_sistema <app> → its .desktop as installed (also /usr/local, Nix…; never the one in your home)
    local c; local IFS=:
    for c in ${XDG_DATA_DIRS:-/usr/local/share:/usr/share} /usr/share; do
        [ -n "$c" ] && [[ "$c" != "$HOME"/* && "$c" != *flatpak* ]] && [ -f "$c/applications/$1.desktop" ] && { echo "$c/applications/$1.desktop"; return 0; }
    done
    return 1
}
apps_ligeras() { # apps_ligeras si|no: launchers for lightweight apps without the NVIDIA variables
    local app d o t marca='# Irokai: versión que se queda'
    escritorio_nvidia && set -- no      # desktop on the NVIDIA card: everything on the NVIDIA card
    local integ; integ="$(solo_integrada_env)"
    local par bin e
    mkdir -p "$HOME/.local/share/applications"
    for par in $APPS_LIGERAS $APPS_CHROMIUM; do
        app="${par%%:*}"; bin="${par#*:}"; e="$SIN_NVIDIA"; [[ "$par" == *:* ]] && e="$integ"
        o="$HOME/.local/share/applications/$app.desktop"
        [ -e "$o" ] && ! grep -q "^$marca" "$o" && continue        # a launcher you made yourself: left alone (it used to be overwritten)
        if [ "$1" = si ] && d="$(lanzador_del_sistema "$app")"; then
            t="$(sed -E "s|^Exec=([^ ]*/)?$bin( \|$)|Exec=$e $bin\2|" "$d")"
            # (nothing to change in it, e.g. it starts through a script of another name: a copy would only hide the original's updates)
            if [ "$t" = "$(cat "$d")" ]; then rm -f "$o"
            else sed "1a $marca en la gráfica integrada (ver «apps_ligeras»)" <<< "$t" > "$o"; fi
        else rm -f "$o"
        fi
    done
    update-desktop-database "$HOME/.local/share/applications" >/dev/null 2>&1
    return 0
}
grafica_dedicada() { # grafica_dedicada si|no: apps opened from now on use the NVIDIA card (PRIME offload)
    [ -e /usr/bin/prime-run ] || grep -qx 0x10de /sys/bus/pci/devices/*/vendor 2>/dev/null || return 0   # no lspci: it wakes up the NVIDIA card
    # with the desktop on Intel, every app on the NVIDIA card copies its frames through the CPU: games only (game mode)
    [ "$1" = si ] && ! escritorio_nvidia && [ "$(cat "$STATE/modo" 2>/dev/null)" != juego ] && set -- no
    local v k
    if [ "$1" = si ]; then
        systemctl --user set-environment $GPU_VARS 2>/dev/null           # apps launched from the desktop (systemd-run)
        dbus-update-activation-environment --systemd $GPU_VARS 2>/dev/null
        for v in $GPU_VARS; do hyprctl eval "hl.env('${v%%=*}', '${v#*=}')" >/dev/null 2>&1; done   # Hyprland keybinds
    else
        dbus-update-activation-environment $(for v in $GPU_VARS; do printf '%s= ' "${v%%=*}"; done) 2>/dev/null
        for v in $GPU_VARS; do k="${v%%=*}"; systemctl --user unset-environment "$k" 2>/dev/null; hyprctl eval "hl.env('$k', '')" >/dev/null 2>&1; done
    fi
}

nivel_efectivo() { # the effects level that applies now (resolves "auto")
    local n="${1:-$RENDIMIENTO}" modo; modo="$(cat "$STATE/modo" 2>/dev/null || echo normal)"
    [ "$modo" = ahorro ] && { echo ligero; return; }
    [ "$n" != auto ] && { echo "$n"; return; }
    enchufado || { echo equilibrado; return; }            # on battery: go easy on the GPU
    # plugged in: "alto" only if the GPU that DRAWS the desktop has headroom, i.e. the one the screens are
    # connected to. On a hybrid laptop (screens on Intel) that's "equilibrado" even with an NVIDIA card.
    local c v pantalla=""
    for c in /sys/class/drm/card*-*; do
        [ "$(cat "$c/status" 2>/dev/null)" = connected ] || continue
        v="$(cat "${c%%-*}/device/vendor" 2>/dev/null)"; [ "$v" = 0x8086 ] && { pantalla=intel; break; }; pantalla="$v"
        # AMD makes both cards and the graphics inside the processor: those borrow a little memory, a card has its own
        [ "$v" = 0x1002 ] && [ "$(cat "${c%%-*}/device/mem_info_vram_total" 2>/dev/null || echo 0)" -lt 3000000000 ] && { pantalla=integrada; break; }
    done
    case "$pantalla" in 0x10de|0x1002) echo alto ;; *) echo equilibrado ;; esac
}
fijar_hz() { # fijar_hz 60|120|144|max: display refresh rate, independent of modes and levels
    local f="$STATE/.hz"; [ "$(cat "$f" 2>/dev/null)" = "$1" ] && return 0
    echo "$1" > "$f"; [ -x "$HOME/.local/bin/pantallas" ] && SILENCIO=1 "$HOME/.local/bin/pantallas" restaurar >/dev/null 2>&1
    return 0
}
aplicar_rendimiento() { # applies the level to Hyprland (blur, shadows); the desktop reads $STATE/.nivel
    local n pasadas sombra blur; n="$(nivel_efectivo "$1")"
    case "$n" in
        alto)        pasadas=2; sombra=true;  blur=true ;;
        equilibrado) pasadas=1; sombra=false; blur=false ;;  # no blur: it doubled GPU cost (transparency alone is almost free)
        ligero)      pasadas=1; sombra=false; blur=false ;;
        *) return 1 ;;
    esac
    mkdir -p "$HYPR_IROKAI"
    cat > "$HYPR_IROKAI/rendimiento.lua" <<EOF
-- Generado por «irokai rendimiento» (nivel: $n). No lo edites a mano.
IROKAI_NIVEL = "$n"
if not (IROKAI_MODO == "juego" or IROKAI_MODO == "ahorro") then   -- los modos juego/ahorro mandan
    hl.config({ decoration = { blur = { enabled = $blur, passes = $pasadas }, shadow = { enabled = $sombra } } })
end
EOF
    hyprctl eval "dofile('$HYPR_IROKAI/rendimiento.lua')" >/dev/null 2>&1
    echo "$n" > "$STATE/.nivel"
}
cmd_rendimiento() { # rendimiento [auto|alto|equilibrado|ligero]
    case "${1:-}" in
        auto|alto|equilibrado|ligero) conf_set RENDIMIENTO "$1"; RENDIMIENTO="$1"; aplicar_rendimiento
            aviso "Rendimiento: $1" "Efectos ahora: $(cat "$STATE/.nivel")" ;;
        *) di "" "Rendimiento: $RENDIMIENTO (ahora: $(nivel_efectivo))  ·  irokai rendimiento [auto|alto|equilibrado|ligero]"
           di "  " "alto: desenfoque y sombras · equilibrado: sin desenfoque ni sombras (mucha menos GPU con fondo animado)"
           di "  " "ligero: sin nada de eso · auto: alto enchufado en equipos potentes, equilibrado con batería" ;;
    esac
}

BLOQUE_GPU_INI="# >>> irokai: escritorio en la gráfica dedicada >>>"
BLOQUE_GPU_FIN="# <<< irokai: escritorio en la gráfica dedicada <<<"
BLOQUE_INT_INI="# >>> irokai: escritorio en la integrada >>>"; BLOQUE_INT_FIN="# <<< irokai: escritorio en la integrada <<<"
BLOQUE_ESC_INI="# >>> irokai: gráfica del escritorio >>>"; BLOQUE_ESC_FIN="# <<< irokai: gráfica del escritorio <<<"
gpu_escritorio() { local m d; read -r m d 2>/dev/null < "$STATE/gpu-escritorio"; echo "${m:-intel} $d"; }   # decided by uwsm/env at login
escritorio_nvidia() { [ "$(gpu_escritorio | cut -d' ' -f1)" = nvidia ]; }
escritorio_dedicada() { case "$(gpu_escritorio | cut -d' ' -f1)" in nvidia|dedicada) return 0 ;; esac; return 1; }
render_escritorio() { # render node (/dev/dri/renderD…) of the GPU that draws the desktop
    local d; d="$(gpu_escritorio | cut -d' ' -f2)"
    if [ -n "$d" ]; then ls "/sys/class/drm/${d##*/}/device/drm/" 2>/dev/null | grep -m1 '^renderD' | sed 's|^|/dev/dri/|'; return; fi
    render_integrada
}
env_integrada() { # writes the uwsm/env block that picks, at login, which GPU draws the desktop
    local env="$CFG/uwsm/env"; mkdir -p "$(dirname "$env")"; touch "$env"
    python3 - "$env" "$BLOQUE_INT_INI" "$BLOQUE_INT_FIN" "$BLOQUE_GPU_INI" "$BLOQUE_GPU_FIN" "$BLOQUE_ESC_INI" "$BLOQUE_ESC_FIN" <<'PY2'
import os, sys
p = sys.argv[1]; pares = list(zip(sys.argv[2::2], sys.argv[3::2]))
s = open(p).read()
for ini, fin in pares:          # drop old blocks (integrada / dedicada) and our own
    if ini in s: s = s[:s.index(ini)].rstrip("\n") + "\n" + s[s.index(fin) + len(fin):].lstrip("\n")
ini, fin = pares[-1]
bloque = ini + r"""
# Which GPU draws the desktop, decided at login (irokai escritorio-gpu auto|integrada|dedicada).
# Rule: the desktop is NEVER drawn on one GPU and shown on the other (that copies every frame through the CPU).
# · auto (default): the dedicated GPU (NVIDIA, AMD or Intel Arc) if a display is CONNECTED to it (its USB-C or
# DisplayPort, a MUX, a desktop PC), with the iGPU's displays turned off; otherwise only the iGPU,
# and the dedicated one sleeps until a game needs it.
# · Safety net: if the session fails to start twice in a row on the dedicated GPU, fall back to the integrated one.
_irk_cfg="$HOME/.config/irokai"; _irk_st="${XDG_STATE_HOME:-$HOME/.local/state}/irokai"; _irk_ca="${XDG_CACHE_HOME:-$HOME/.cache}/irokai"
mkdir -p "$_irk_st" "$_irk_ca"
_irk_pref=$(cat "$_irk_cfg/escritorio-gpu" 2>/dev/null); [ -f "$_irk_cfg/escritorio-nvidia" ] && _irk_pref=dedicada
case "$_irk_pref" in intel|integrada) _irk_pref=integrada ;; nvidia|dedicada) _irk_pref=dedicada ;; *) _irk_pref=auto ;; esac
_irk_ded() { # dedicated? NVIDIA always · Intel outside 00:02 (Arc) · AMD with more than 2 GB of its own memory
    case "$(cat "$1/device/vendor" 2>/dev/null)" in
        0x10de) return 0 ;;
        0x8086) case "$(basename "$(readlink -f "$1/device")")" in 0000:00:*) return 1 ;; *) return 0 ;; esac ;;
        0x1002) [ "$(cat "$1/device/mem_info_vram_total" 2>/dev/null || echo 0)" -gt 2147483648 ] ;;
        *) return 1 ;;
    esac
}
_irk_ded_dev=""; _irk_ded_nv=""; _irk_int=""; _irk_int_pant=""; _irk_resto=""; _irk_n_gpu=0
for _c in "${IROKAI_SYS:-/sys}"/class/drm/card[0-9]*; do
    case "${_c##*/}" in *-*) continue ;; esac
    [ -e "$_c/device/vendor" ] || continue
    _irk_n_gpu=$((_irk_n_gpu + 1)); _d="/dev/dri/${_c##*/}"; _p=""
    for _o in "$_c"/"${_c##*/}"-* "$_c"-*; do [ "$(cat "$_o/status" 2>/dev/null)" = connected ] && _p=1; done
    if _irk_ded "$_c"; then
        if [ -n "$_p" ] && [ -z "$_irk_ded_dev" ]; then _irk_ded_dev="$_d"; [ "$(cat "$_c/device/vendor")" = 0x10de ] && _irk_ded_nv=1
        else _irk_resto="${_irk_resto:+$_irk_resto:}$_d"; fi
    elif [ -n "$_p" ] && [ -z "$_irk_int_pant" ]; then _irk_int_pant="$_d"
    elif [ -z "$_irk_int" ]; then _irk_int="$_d"
    fi
done
[ -n "$_irk_int_pant" ] && _irk_int="$_irk_int_pant"
_irk_usar=integrada
# The dedicated GPU only draws with a display connected to it (even when forced): otherwise every frame would go through the CPU
if [ -n "$_irk_ded_dev" ] && [ "$_irk_pref" != integrada ]; then
    _irk_n=$(cat "$_irk_ca/nv-intentos" 2>/dev/null || echo 0)
    if [ "$_irk_n" -lt 2 ] && [ ! -f "$_irk_st/nv-fallo" ]; then _irk_usar=dedicada; echo $((_irk_n + 1)) > "$_irk_ca/nv-intentos"
    else touch "$_irk_st/nv-fallo"; rm -f "$_irk_ca/nv-intentos"; fi
fi
if [ "$_irk_usar" = dedicada ]; then
    # open the iGPU too (its displays stay off) so unplugging the cable doesn't leave you in the dark
    export AQ_DRM_DEVICES="$_irk_ded_dev${_irk_int:+:$_irk_int}"
    [ -n "$_irk_ded_nv" ] && export __GLX_VENDOR_LIBRARY_NAME=nvidia LIBVA_DRIVER_NAME=nvidia NVD_BACKEND=direct
    echo "$([ -n "$_irk_ded_nv" ] && echo nvidia || echo dedicada) $_irk_ded_dev" > "$_irk_st/gpu-escritorio"
elif [ -n "$_irk_int" ]; then
    # integrated: Hyprland doesn't open the dedicated GPU for displays (no cross-GPU copies, the card stays asleep).
    # A display connected to the dedicated GPU isn't used in this mode: the laptop panel is.
    export AQ_DRM_DEVICES="$_irk_int"
    echo "$([ "$_irk_n_gpu" -gt 1 ] && echo intel || echo unica) $_irk_int" > "$_irk_st/gpu-escritorio"
else
    echo "unica" > "$_irk_st/gpu-escritorio"          # a single GPU (or only dedicated ones): Hyprland uses whatever is there
fi
unset -f _irk_ded
unset _irk_cfg _irk_st _irk_ca _irk_pref _irk_ded_dev _irk_ded_nv _irk_int _irk_int_pant _irk_resto _irk_n_gpu _irk_usar _irk_n _c _o _d _p
""" + fin + "\n"
s = s.rstrip("\n") + "\n" + bloque
open(p + ".tmp", "w").write(s); os.replace(p + ".tmp", p)
PY2
}
perfil_por_pantalla() { # automatic profiles: PERFIL_EXTERNA with an external monitor plugged in, PERFIL_PORTATIL without (irokai.conf)
    local c ext=0 n
    for c in "${IROKAI_SYS:-/sys}"/class/drm/card*-*; do
        [ "$(cat "$c/status" 2>/dev/null)" = connected ] || continue
        n="${c##*/}"; case "${n#card*-}" in eDP*|LVDS*|DSI*) ;; *) ext=1 ;; esac   # card1-HDMI-A-1 → HDMI-A-1
    done
    if [ "$ext" = 1 ]; then n="${PERFIL_EXTERNA:-}"; else n="${PERFIL_PORTATIL:-}"; fi
    [ -n "$n" ] && [ -d "$CFG/irokai/perfiles/$n" ] || return 0
    [ "$(cat "$STATE/.perfil-auto" 2>/dev/null)" = "$n" ] && return 0   # already applied: don't repeat it on every monitor flicker
    echo "$n" > "$STATE/.perfil-auto"
    cmd_perfil poner "$n" >/dev/null 2>&1
    aviso "Escritorio «$n»" "$([ "$ext" = 1 ] && echo "Monitor externo conectado" || echo "Solo la pantalla del portátil")" monitor
}
monitor_nuevo() { # Hyprland connected or woke a display: right GPU, and the animated wallpaper there too
    rm -f "$STATE/.pantalla-tam"   # the new display may be a different size: wallpaper copies get recomputed
    gpu_pantallas
    [ -f "$STATE/animado" ] && pgrep -x mpvpaper >/dev/null || return 0
    # wait for the displays to finish powering on (all with dpmsStatus), 3 s max
    esperar_a 3 bash -c 'hyprctl monitors -j 2>/dev/null | python3 -c "import sys,json;m=json.load(sys.stdin);sys.exit(0 if m and all(x.get(\"dpmsStatus\") for x in m) else 1)"'
    # the video has to be in the right place (every display if there's one; the primary one if several)
    local ahora; ahora="$(tr '\0' '\n' < /proc/"$(pgrep -x mpvpaper | head -1)"/cmdline 2>/dev/null | tail -2 | head -1)"
    [ "$ahora" != "$(salida_animado)" ] && ( cmd_animado restaurar ) >/dev/null 2>&1
    return 0
}
gpu_pantallas() { # with the desktop on the dedicated GPU, turn off the other GPUs' displays (or frames get copied by the CPU)
    local f="$CFG/hypr/config/irokai/gpu.lua" c n card esc="" suya="" otras="" t
    t="-- Generado por Irokai (gráfica del escritorio, «irokai escritorio-gpu»). No editar a mano."$'\n'
    if escritorio_dedicada; then
        esc="$(gpu_escritorio | cut -d' ' -f2)"; esc="${esc##*/}"
        for c in "${IROKAI_SYS:-/sys}"/class/drm/card*-*; do
            [ "$(cat "$c/status" 2>/dev/null)" = connected ] || continue
            n="${c##*/}"; card="${n%%-*}"; n="${n#*-}"
            if [ "$card" = "$esc" ]; then suya=1; else otras="$otras $n"; fi
        done
        if [ -n "$suya" ]; then
            for n in $otras; do t+="hl.monitor({ output = \"$n\", disabled = true })"$'\n'; done
            rm -f "$STATE/.gpu-aviso"
        elif [ ! -f "$STATE/.gpu-aviso" ]; then   # the dedicated GPU's monitor was unplugged: turn the laptop panel on so the screen isn't left dark
            touch "$STATE/.gpu-aviso"
            notify-send -a Irokai -u critical -i video-display "$(t "Monitor de la gráfica dedicada desconectado")" \
                "$(t "El portátil se ha encendido para que no te quedes sin imagen, pero así la CPU copia cada fotograma. Guarda y cierra sesión: al volver a entrar irá todo en la integrada.")" 2>/dev/null
        fi
    fi
    mkdir -p "${f%/*}"
    [ "$(cat "$f" 2>/dev/null)"$'\n' = "$t" ] && return 0      # no change: no reload (and no loop)
    printf '%s' "$t" > "$f"; hyprctl reload >/dev/null 2>&1
}
gpu_nombre() { # GPU name without "lspci" (which wakes the NVIDIA card): ids from /sys + the pci.ids database
    local d="${1:-}" v i; [[ "$d" == /* ]] || d="/sys/class/drm/$d/device"
    v="$(cat "$d/vendor" 2>/dev/null)"; v="${v#0x}"; i="$(cat "$d/device" 2>/dev/null)"; i="${i#0x}"
    awk -v v="$v" -v i="$i" '/^[0-9a-f]{4} /{ven=($1==v); if(ven) vn=substr($0,7); next}
        ven && $0 ~ "^\t"i" " {sub(/^\t[0-9a-f]{4}  /,""); sub(/^(Advanced Micro Devices, Inc\. \[AMD\/ATI\]|NVIDIA Corporation|Intel Corporation) /,""); print vn" · "$0; exit}' \
        /usr/share/hwdata/pci.ids 2>/dev/null | sed 's/Corporation · /· /'
}
cmd_escritorio_gpu() { # escritorio-gpu auto|integrada|dedicada|estado: which GPU draws the desktop (from next login)
    local pref="$USERCFG/escritorio-gpu" m="${1:-estado}"
    case "$m" in intel) m=integrada ;; nvidia) m=dedicada ;; esac
    case "$m" in
        auto|integrada|dedicada)
            mkdir -p "$USERCFG"; echo "$m" > "$pref"
            rm -f "$USERCFG/escritorio-nvidia" "$CACHE/nv-intentos" "$STATE/nv-fallo"; env_integrada
            case "$m" in
                auto)      hecho "Automático: con una pantalla conectada a la gráfica dedicada (USB-C, DisplayPort, sobremesa),"
                           di "    " "el escritorio irá en ella; si no, en la integrada y la dedicada dormida para juegos." ;;
                integrada) hecho "Siempre en la integrada (la dedicada solo para juegos). Un monitor conectado a la dedicada no se usará." ;;
                dedicada)  hecho "En la dedicada siempre que tenga una pantalla conectada (si no, en la integrada: nunca se"
                           di "    " "dibuja en una gráfica para mostrarlo por la otra). Las pantallas de la integrada se apagan." ;;
            esac
            di "    " "Se aplica al cerrar sesión y volver a entrar. Si con la dedicada fallara 2 veces, vuelve sola a la integrada." ;;
        *) local d p en dev c n card nombre
           d="$(hypr_env AQ_DRM_DEVICES)"
           p="$(cat "$pref" 2>/dev/null)"; [ -f "$USERCFG/escritorio-nvidia" ] && p=dedicada
           read -r en dev <<< "$(gpu_escritorio)"
           echo "Modo: ${p:-auto}"
           case "$en" in
               nvidia|dedicada) di "" "Ahora el escritorio va en: la dedicada · $(gpu_nombre "${dev##*/}")" ;;
               intel) di "" "Ahora el escritorio va en: la integrada · $(gpu_nombre "${dev##*/}") (dedicada libre para juegos)" ;;
               unica) di "" "Ahora el escritorio va en: la única gráfica del equipo" ;;
           esac
           [ -n "$d" ] && di "" "Hyprland usa: $d"
           [ -f "$STATE/nv-fallo" ] && di "" "Aviso: la dedicada falló al iniciar 2 veces; se usa la integrada. Reintenta con: irokai escritorio-gpu auto"
           for c in /sys/class/drm/card*-*; do
               [ "$(cat "$c/status" 2>/dev/null)" = connected ] || continue
               n="${c##*/}"; card="${n%%-*}"
               printf '  pantalla %-9s → %s\n' "${n#*-}" "$(gpu_nombre "$card")"
           done ;;
    esac
}

cmd_tiempo() { # tiempo sincronizar | ciudad <name> | auto
    # Weather is located and downloaded by Irokai Shell (servicios/Tiempo.qml, "tiempo" IPC). This used to only touch
    # Noctalia's files, and with Noctalia stopped "tiempo ciudad Madrid" always answered "not found"
    case "${1:-sincronizar}" in
        ciudad) [[ "${2:-}" =~ ^[[:alpha:][:space:],.\'-]{2,60}$ ]] || die "Escribe una ciudad (solo letras)" ;;
        auto|sincronizar) ;;
        *) die "Uso: irokai tiempo [sincronizar | ciudad <nombre> | auto]" ;;
    esac
    shell_vivo || die "El escritorio no está en marcha"
    case "${1:-sincronizar}" in
        ciudad) # check the city exists before saving it (otherwise an impossible city stuck and the weather showed "no data")
                # (works offline: the city list ships with Irokai, share/ciudades.tsv.gz)
                local n; n="$(python3 -I "$SHARE/tiempo.py" --buscar "$2" 2>/dev/null)"
                [ -n "$n" ] || die "No encuentro «$2». Prueba con el nombre de una ciudad cercana, «Ciudad, ES» para elegir país, o «auto»"
                qs_ipc tiempo ciudad "$2" >/dev/null ;;
        auto)   qs_ipc tiempo ciudad auto >/dev/null ;;
        *)      qs_ipc tiempo actualizar >/dev/null ;;
    esac
    local i r; for i in $(seq 24); do sleep 0.5; r="$(qs_ipc tiempo resumen 2>/dev/null)"; [[ "$r" == *°* ]] && break; done
    [[ "$r" == *°* ]] && di "${c_g}✔${c_r} " "Tiempo al día · $r" || die "No se pudo bajar el tiempo (${r:-sin conexión})"
}
