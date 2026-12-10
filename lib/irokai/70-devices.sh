# shellcheck shell=bash
# 色界 Irokai CLI module: Battery limit, mouse, keyboard, equaliser, Discord/VS Code theming, dock and apps.
# Sourced by bin/irokai (in file-name order, which is the original order: some modules set variables at load time).
# Uses the globals set up in bin/irokai: IROKAI_HOME, SHARE, CFG, USERCFG, STATE, CACHE, CONF and the settings in irokai.conf.

# ── Battery charge limit (laptops that support it: ASUS, Lenovo, Dell, Huawei… with charge_control_end_threshold)
bateria_archivo() { # path of the limit file, or nothing if the laptop doesn't have one (IROKAI_SYS_BATERIA: for tests)
    local f
    for f in ${IROKAI_SYS_BATERIA:-/sys/class/power_supply/BAT*/charge_control_end_threshold}; do [ -e "$f" ] && { echo "$f"; return 0; }; done
    return 1
}
BATERIA_REGLA="/etc/udev/rules.d/90-irokai-bateria.rules"
bateria_aplicar() { # writes the saved limit (at login: many laptops forget it on shutdown). 2 = missing permission
    local f; f="$(bateria_archivo)" || return 0
    [ -n "${BATERIA_LIMITE:-}" ] || return 0
    [ -w "$f" ] || return 2
    printf '%s\n' "$BATERIA_LIMITE" > "$f" 2>/dev/null || return 2
}
cmd_bateria() { # bateria [limite 60…100 | permiso]: only charge up to a percentage (makes the battery last longer)
    local f n; source "$CONF" 2>/dev/null
    f="$(bateria_archivo)" || die "Este portátil no deja limitar la carga (o no tiene batería)"
    case "${1:-}" in
        "") echo "Límite de carga: $(cat "$f") %$([ -w "$f" ] || echo ' (para cambiarlo: irokai bateria permiso, una vez)')" ;;
        limite)
            n="${2:-}"; [[ "$n" =~ ^([6-9][0-9]|100)$ ]] || die "Uso: irokai bateria limite 60…100 (80 es lo recomendado)"
            conf_set BATERIA_LIMITE "$n"; BATERIA_LIMITE="$n"
            if bateria_aplicar; then echo "  ✔ La batería se cargará hasta el $n %"
            else echo "  ! Guardado, pero falta un permiso (una sola vez): irokai bateria permiso"; return 2; fi ;;
        permiso)
            # a udev rule lets the wheel group (sudo users) write the limit, across reboots too
            printf '%s\n' 'ACTION=="add|change", SUBSYSTEM=="power_supply", KERNEL=="BAT*", ATTR{charge_control_end_threshold}=="*", RUN+="/usr/bin/chgrp wheel /sys%p/charge_control_end_threshold", RUN+="/usr/bin/chmod 664 /sys%p/charge_control_end_threshold"' \
                | sudo tee "$BATERIA_REGLA" >/dev/null || die "Sin permiso de administrador"
            sudo chgrp wheel "$f" && sudo chmod 664 "$f" || die "No se pudo dar el permiso"
            echo "  ✔ Listo: Irokai ya puede limitar la carga (también tras reiniciar)"
            [ -n "${BATERIA_LIMITE:-}" ] && bateria_aplicar && echo "  ✔ Límite aplicado: $BATERIA_LIMITE %"; return 0 ;;
        *) die "Uso: irokai bateria [limite 60…100 | permiso]" ;;
    esac
}

cmd_raton() { # raton [velocidad -1…1 | aceleracion si|no | natural si|no | toque si|no | sistema]: mouse and touchpad
    local f="$HYPR_IROKAI/raton.lua" k v
    source "$CONF" 2>/dev/null
    case "${1:-}" in
        "") for k in sensitivity accel_profile touchpad:natural_scroll touchpad:tap_to_click; do
                printf '%-24s %s\n' "$k" "$(hyprctl getoption "input:$k" 2>/dev/null | head -1 | sed 's/^[a-z]*: //')"; done; return 0 ;;
        sistema|quitar) conf_set RATON_VELOCIDAD ""; conf_set RATON_ACELERACION ""; conf_set RATON_NATURAL ""; conf_set RATON_TOQUE ""
                        rm -f "$f"; recargar_hypr; echo "  ✔ Ratón y touchpad: los de tu configuración"; return 0 ;;
        velocidad)  v="${2:-}"; v="${v/,/.}"; [[ "$v" =~ ^-?(0(\.[0-9]{1,2})?|1(\.0+)?)$ ]] || die "La velocidad va de -1 (lenta) a 1 (rápida); 0 es la normal"
                    conf_set RATON_VELOCIDAD "$v"; RATON_VELOCIDAD="$v" ;;
        aceleracion|natural|toque)
                    [[ "${2:-}" =~ ^(si|no)$ ]] || die "Uso: irokai raton $1 si|no"
                    k="RATON_${1^^}"; [ "$1" = aceleracion ] && k=RATON_ACELERACION
                    conf_set "$k" "$2"; printf -v "$k" '%s' "$2" ;;
        *) die "Uso: irokai raton [velocidad -1…1 | aceleracion si|no | natural si|no | toque si|no | sistema]" ;;
    esac
    # only what was changed here; everything else stays as your Hyprland config has it
    local in="" tp=""
    [ -n "${RATON_VELOCIDAD:-}" ] && in+="sensitivity = ${RATON_VELOCIDAD}, "
    [ -n "${RATON_ACELERACION:-}" ] && in+="accel_profile = \"$([ "$RATON_ACELERACION" = si ] && echo adaptive || echo flat)\", "
    [ -n "${RATON_NATURAL:-}" ] && tp+="natural_scroll = $([ "$RATON_NATURAL" = si ] && echo true || echo false), "
    [ -n "${RATON_TOQUE:-}" ] && tp+="tap_to_click = $([ "$RATON_TOQUE" = si ] && echo true || echo false), "
    [ -n "$tp" ] && in+="touchpad = { ${tp%, } }, "
    mkdir -p "$HYPR_IROKAI"
    {   echo '-- Generado por «irokai raton» (Centro → Ajustes → Ratón y touchpad). Para quitarlo: irokai raton sistema'
        echo "hl.config({ input = { ${in%, } } })"; } > "$f"
    tiene hyprctl && { hyprctl eval "dofile('$f')" 2>/dev/null | grep -qx ok || recargar_hypr; }
    echo "  ✔ Ratón y touchpad: ${1} ${2:-}"
}

cmd_teclado() { # teclado [es,us | sistema]: keyboard layouts (the first one is used at startup; Alt+Shift switches)
    local f="$HYPR_IROKAI/teclado.lua" cur
    case "${1:-}" in
        "") hyprctl getoption input:kb_layout 2>/dev/null | sed -n 's/^str: //p' | grep -vxF '[[EMPTY]]' ;;
        sistema|quitar)   # back to what your Hyprland config says
            rm -f "$f"; conf_set TECLADO ""; recargar_hypr; echo "  ✔ Teclado: el de tu configuración" ;;
        *)  # ends up in Lua that Hyprland runs: layout codes only (es, us, latam…), up to 4
            [[ "$1" =~ ^[a-z]{2,8}(,[a-z]{2,8}){0,3}$ ]] || die "Uso: irokai teclado es,us  (códigos de idioma del teclado, hasta 4)"
            local c; for c in ${1//,/ }; do
                [ ! -d /usr/share/X11/xkb/symbols ] || [ -f "/usr/share/X11/xkb/symbols/$c" ] || die "No existe el teclado «$c» (mira /usr/share/X11/xkb/symbols)"
            done
            # with more than one, a switch key is needed: Alt+Shift, unless your config already has one
            cur="$(hyprctl getoption input:kb_options 2>/dev/null | sed -n 's/^str: //p')"
            [[ "$cur" =~ ^[A-Za-z0-9_:,]*$ ]] || cur=""
            # (the one Irokai set earlier doesn't count as "yours", otherwise going from es,us to es,fr lost the key after a reboot)
            cur="$(tr ',' '\n' <<< "$cur" | grep -vx 'grp:alt_shift_toggle' | grep -v '^$' | paste -sd, -)"
            mkdir -p "$HYPR_IROKAI"
            {   echo '-- Generado por «irokai teclado» (Centro → Ajustes → Idiomas del teclado). Para quitarlo: irokai teclado sistema'
                if [[ "$1" == *,* && "$cur" != *grp:* ]]; then
                    echo "hl.config({ input = { kb_layout = \"$1\", kb_variant = \"\", kb_options = \"${cur:+$cur,}grp:alt_shift_toggle\" } })"
                else echo "hl.config({ input = { kb_layout = \"$1\", kb_variant = \"\" } })"; fi
            } > "$f"
            conf_set TECLADO "$1"
            tiene hyprctl && { hyprctl eval "dofile('$f')" 2>/dev/null | grep -qx ok || recargar_hypr; }
            echo "  ✔ Teclado: ${1//,/ + }$([[ "$1" == *,* ]] && echo " (Alt+Mayús o clic en la barra para cambiar)")" ;;
    esac
}

cmd_ecualizador() { # ecualizador [lista | <preset>]: EasyEffects output presets (if installed)
    # EasyEffects 7 (~/.config), 8 (~/.local/share) and Flatpak folders. Loaded with its -l (--load-preset) option.
    local dirs=("$CFG/easyeffects/output" "${XDG_DATA_HOME:-$HOME/.local/share}/easyeffects/output"
                "$HOME/.var/app/com.github.wwmm.easyeffects/config/easyeffects/output"
                "$HOME/.var/app/com.github.wwmm.easyeffects/data/easyeffects/output")
    local ee=()
    if tiene easyeffects; then ee=(easyeffects)
    elif tiene flatpak && flatpak info com.github.wwmm.easyeffects >/dev/null 2>&1; then ee=(flatpak run com.github.wwmm.easyeffects); fi
    ee_perfiles() { local d f; for d in "${dirs[@]}"; do for f in "$d"/*.json; do [ -f "$f" ] && basename "$f" .json; done; done | sort -u; }
    case "${1:-lista}" in
        lista) [ ${#ee[@]} -gt 0 ] || return 0; ee_perfiles ;;     # no EasyEffects: nothing (the panel hides the section)
        *)  [ ${#ee[@]} -gt 0 ] || die "EasyEffects no está instalado (sudo pacman -S easyeffects)"
            local hay; hay="$(ee_perfiles)"; grep -qxF -- "$1" <<< "$hay" || die "No hay un perfil de EasyEffects llamado «$1» (irokai ecualizador lista)"
            "${ee[@]}" -l "$1" >/dev/null 2>&1 || die "EasyEffects no pudo cargar «$1»"
            echo "${c_g}✔${c_r} Ecualizador: $1" ;;
    esac
}
cmd_discord() { # matching Discord (Vesktop): OPTIONAL, at the user's own risk
    local v="$CFG/vesktop" nc="$CFG/noctalia/config.toml"
    case "${1:-estado}" in
        activar)
            cat <<EOF
${c_a}⚠ Antes de activar Discord a juego, lee esto:${c_r}
  · Se usa ${c_b}Vesktop${c_r} (con ${c_b}Vencord${c_r}), un cliente de Discord de la comunidad (licencia GPL)
    que añade temas y plugins. ${c_b}No es la aplicación oficial de Discord${c_r}.
  · Las condiciones de Discord no permiten modificar su cliente: Discord podría limitar o
    suspender tu cuenta. ${c_b}La decisión y la responsabilidad son tuyas${c_r}, no de Irokai.
  · Es un extra de terceros: Irokai no lo desarrolla ni lo mantiene, ${c_b}no da garantía ni soporte${c_r} sobre él
    y ${c_b}no se hace responsable${c_r} de fallos, de cambios en la app ni de lo que pase con tu cuenta.
  · Puedes quitarlo cuando quieras con: irokai discord desactivar
EOF
            local x; read -rp "  Escribe ACEPTO para continuar: " x; x="${x// /}"; [ "${x^^}" = ACEPTO ] || { echo "  No se ha activado."; return 0; }
            if ! tiene vesktop; then
                echo "  Instalando Vesktop…"
                { tiene paru && "$SHARE/aur_seguro.sh" vesktop-bin >/dev/null && paru -S --needed --noconfirm --skipreview vesktop-bin; } \
                  || { tiene flatpak && flatpak install -y flathub dev.vencord.Vesktop; } || die "No se pudo instalar Vesktop"
            fi
            pkill -x vesktop 2>/dev/null; esperar_a 3 bash -c "! pgrep -x vesktop >/dev/null"
            mkdir -p "$v/settings" "$v/themes"
            # native Wayland and screen sharing through PipeWire
            printf -- '--ozone-platform-hint=auto\n--enable-features=WaylandWindowDecorations,WebRTCPipeWireCapturer\n' > "$CFG/vesktop-flags.conf"
            # useful Vencord plugins (any you already have are kept)
            IROKAI_SHARE="$SHARE" python3 - "$v/settings/settings.json" <<'PY2' || true
import os, sys; sys.path.insert(0, os.environ["IROKAI_SHARE"]); import jsonc
def cambio(d):
    pl = d.setdefault("plugins", {})
    for n in ("SpotifyControls", "Translate", "MessageLogger", "ClearURLs", "CallTimer", "PlatformIndicators", "VolumeBooster"):
        pl.setdefault(n, {})["enabled"] = True
    d["enabledThemes"] = ["noctalia.theme.css"]; d["useQuickCss"] = True
jsonc.editar(sys.argv[1], cambio)
PY2
            # wallpaper colours: template + live update, with a fade and no reload
            grep -q '"discord"' "$nc" 2>/dev/null || sed -i 's/^\(\s*community_ids = \[\)/\1 "discord",/' "$nc"
            grep -q 'community_ids' "$nc" || sed -i 's/^\(\s*\)builtin_ids = \[/\1enable_community_templates = true\n\1community_ids = [ "discord" ]\n\1builtin_ids = [/' "$nc"
            mkdir -p "$CFG/systemd/user"
            local u; for u in irokai-vesktop.path irokai-vesktop.service; do
                sed "s|%h/Proyectos/irokai|$IROKAI_HOME|g" "$SHARE/systemd/$u" > "$CFG/systemd/user/$u"
            done
            systemctl --user daemon-reload; systemctl --user enable --now irokai-vesktop.path >/dev/null 2>&1
            vesktop_tema
            date -Iseconds > "$STATE/discord-aceptado"
            echo "  ✔ Discord a juego activado. Abre Vesktop (inicia sesión una vez): cambiará de color con cada fondo." ;;
        desactivar)
            systemctl --user disable --now irokai-vesktop.path >/dev/null 2>&1
            sed -i 's/ "discord",//; s/"discord", //; s/\[ "discord" \]/[ ]/' "$nc" 2>/dev/null
            python3 - "$v/settings/quickCss.css" <<'PY2'
import os, sys
p = sys.argv[1]; INI, FIN = "/* irokai-colores:inicio", "/* irokai-colores:fin */"
if os.path.exists(p):
    q = open(p).read()
    if INI in q and FIN in q: open(p, "w").write((q[:q.index(INI)] + q[q.index(FIN) + len(FIN):]).strip() + "\n")
PY2
            rm -f "$STATE/discord-aceptado"
            echo "  ✔ Discord ya no cambia de color. (Vesktop sigue instalado; para quitarlo: paru -Rns vesktop-bin)" ;;
        *) [ -f "$STATE/discord-aceptado" ] && echo "Discord a juego: activado (aceptado el $(cat "$STATE/discord-aceptado"))" || echo "Discord a juego: no activado (irokai discord activar)" ;;
    esac
}

vscode_fondo_enlazar() { # VS Code's background always points at the current wallpaper (a symlink updated on every change)
    [ -f "$STATE/vscode-fondo-aceptado" ] || return 0
    local img; img="$(imagen_actual)"; [ -f "$img" ] || return 0
    [ -f "$STATE/animado" ] || img="$(a_pantalla "$img")"     # the screen-sized copy (a 4K image weighs 4× as much in VS Code)
    mkdir -p "$CACHE"; ln -sfn "$img" "$CACHE/vscode-fondo"
}
vscode_fondo() { # vscode fondo activar|desactivar: the wallpaper behind the code ("background" extension)
    local js; js="$(ls /usr/share/code/resources/app/out/vs/workbench/workbench.desktop.main.js /opt/visual-studio-code/resources/app/out/vs/workbench/workbench.desktop.main.js 2>/dev/null | head -1)"
    case "${1:-estado}" in
        activar)
            cat <<EOF
${c_a}⚠ Antes de poner tu fondo de pantalla dentro de VS Code, lee esto:${c_r}
  · Se usa la extensión ${c_b}background${c_r} (shalldie, licencia MIT), que ${c_b}modifica archivos internos de VS Code${c_r}.
  · VS Code mostrará el aviso «tu instalación parece dañada»: es normal con esta extensión, puedes ignorarlo.
  · Necesita permiso de escritura en la carpeta de VS Code (te pedirá la contraseña una vez).
  · Una actualización de VS Code puede deshacerlo o dar problemas hasta que se vuelva a aplicar.
    ${c_b}La decisión y la responsabilidad son tuyas${c_r}, no de Irokai.
  · Es un extra de terceros: Irokai no lo desarrolla ni lo mantiene, ${c_b}no da garantía ni soporte${c_r} sobre él
    y ${c_b}no se hace responsable${c_r} de fallos, de cambios en la app ni de lo que pase con tu cuenta.
  · Se quita con: irokai vscode fondo desactivar
EOF
            local x; read -rp "  Escribe ACEPTO para continuar: " x; x="${x// /}"; [ "${x^^}" = ACEPTO ] || { echo "  No se ha activado."; return 0; }
            tiene code || die "VS Code no está instalado"
            [ -n "$js" ] || die "No encuentro los archivos de VS Code"
            code --install-extension shalldie.background --force >/dev/null 2>&1
            local dir="${js%/resources/*}"
            [ -w "$js" ] || sudo chown -R "$USER" "$dir" || die "Sin permiso para escribir en $dir"
            date -Iseconds > "$STATE/vscode-fondo-aceptado"; vscode_fondo_enlazar
            IROKAI_SHARE="$SHARE" python3 - "$CFG/Code/User/settings.json" "file://$CACHE/vscode-fondo" <<'PY2' || die "No se cambió settings.json de VS Code (mira el aviso de arriba)"
import os, sys; sys.path.insert(0, os.environ["IROKAI_SHARE"]); import jsonc
img = sys.argv[2]
def cambio(d):
    d["background.enabled"] = True
    d["background.fullscreen"] = {"images": [img], "opacity": 0.08, "size": "cover", "position": "center", "styles": [], "interval": 0, "random": False}
    d["background.editor"] = {"useFront": True, "style": {}, "styles": [], "images": [], "interval": 0, "random": False}
jsonc.editar(sys.argv[1], cambio)
PY2
            echo "  ✔ Listo. Abre VS Code (o recarga la ventana: Ctrl+Shift+P → «Reload Window»)."
            echo "    Tu fondo saldrá detrás del código y cambiará con cada fondo nuevo." ;;
        desactivar)
            [ -f "$CFG/Code/User/settings.json" ] && { IROKAI_SHARE="$SHARE" python3 - "$CFG/Code/User/settings.json" <<'PY2' || die "No se cambió settings.json de VS Code (mira el aviso de arriba)"
import os, sys; sys.path.insert(0, os.environ["IROKAI_SHARE"]); import jsonc
jsonc.editar(sys.argv[1], lambda d: d.__setitem__("background.enabled", False))
PY2
            }
            rm -f "$STATE/vscode-fondo-aceptado" "$CACHE/vscode-fondo"
            echo "  ✔ Quitado (abre VS Code una vez para que la extensión deshaga sus cambios; luego puedes desinstalarla)." ;;
        *) [ -f "$STATE/vscode-fondo-aceptado" ] && echo "Fondo en VS Code: activado" || echo "Fondo en VS Code: no activado (irokai vscode fondo activar)" ;;
    esac
}

cmd_vscode() { # matching VS Code: comfortable settings, Wayland and recommended extensions (doesn't remove yours)
    [ "${1:-}" = fondo ] && { shift; vscode_fondo "$@"; return; }
    case "${1:-}" in ""|es) ;; *) die "Uso: irokai vscode [es | fondo …]" ;; esac     # only "es" (Spanish UI) is accepted as an argument
    tiene code || die "VS Code no está instalado (paru -S visual-studio-code-bin)"
    mkdir -p "$CFG/Code/User"
    IROKAI_SHARE="$SHARE" python3 - "$CFG/Code/User/settings.json" "$IROKAI_HOME/config/vscode/settings.json" <<'PY2' || die "No se cambió settings.json de VS Code (mira el aviso de arriba)"
import os, sys; sys.path.insert(0, os.environ["IROKAI_SHARE"]); import jsonc
base = jsonc.leer(sys.argv[2])
def cambio(d):
    n = 0
    for k, v in base.items():
        if k not in d: d[k] = v; n += 1
    return n
print(f"  ✔ {jsonc.editar(sys.argv[1], cambio)} ajustes nuevos (los tuyos se respetan)")
PY2
    cp "$IROKAI_HOME/config/vscode/code-flags.conf" "$CFG/code-flags.conf"
    # full theme generated from the wallpaper ("vscode" template)
    local nc="$CFG/noctalia/config.toml"
    if [ -f "$nc" ] && ! grep -q '"vscode"' "$nc"; then
        python3 - "$nc" <<'PY2'
import os, re, sys
p = sys.argv[1]; s = open(p).read()
s = re.sub(r'community_ids = \[ ?(.*?) ?\]', lambda m: 'community_ids = [ ' + (m.group(1) + ', "vscode"').lstrip(', ') + ' ]', s, count=1)
t = p + ".irokai-tmp"; open(t, "w").write(s); os.replace(t, p)
PY2
    fi
    vscode_plantilla_desviar
    local e; for e in noctalia.noctaliatheme pkief.material-icon-theme pkief.material-product-icons usernamehw.errorlens; do code --install-extension "$e" --force >/dev/null 2>&1 && echo "  ✔ extensión $e"; done
    [ "${1:-}" = es ] && code --install-extension ms-ceintl.vscode-language-pack-es >/dev/null 2>&1 && echo "  ✔ VS Code en español"
    aplicar_estilo "$(cmd_estilo actual)" >/dev/null 2>&1
    echo "  ✔ VS Code listo y con los colores de tu estética (Wayland nativo). Ábrelo de nuevo si estaba abierto."
}

cmd_dock() { # dock [lista|poner|quitar|subir|bajar <app>]: apps pinned to the Irokai Shell dock (dockFijados setting)
    local a="${1:-lista}" app="${2:-}" actual nueva
    a="${a/añadir/poner}"; a="${a/fijar/poner}"; [ "$a" = estado ] && a=lista
    if shell_vivo; then actual="$(qs_ipc ajuste obtener dockFijados)"
    else actual="$(python3 -c 'import json,sys; print(json.dumps(json.load(open(sys.argv[1])).get("dockFijados", [])))' "$CFG/irokai/shell.json" 2>/dev/null)"; fi
    [ -n "$actual" ] || actual="[]"
    nueva="$(python3 - "$actual" "$a" "$app" <<'PY'
import json, sys
l, a, app = json.loads(sys.argv[1] or "[]"), sys.argv[2], sys.argv[3].strip()
if a == "lista":
    print("\n".join(l) or "(ninguna)"); sys.exit(3)
if not app:
    sys.exit("Uso: irokai dock poner|quitar|subir|bajar <app>")
encontrada = next((x for x in l if x.lower() == app.lower()), None)
if a == "poner":
    if encontrada: sys.exit(4)
    l.append(app)
elif a in ("quitar", "subir", "bajar"):
    if not encontrada: sys.exit(f"«{app}» no está en el dock")
    i = l.index(encontrada)
    if a == "quitar": l.pop(i)
    else:
        j = i - 1 if a == "subir" else i + 1
        if 0 <= j < len(l): l[i], l[j] = l[j], l[i]
else:
    sys.exit("Uso: irokai dock [lista|poner|quitar|subir|bajar <app>]")
print(json.dumps(l))
PY
)"; local rc=$?
    case $rc in
        3) printf '%s\n' "$nueva"; return 0 ;;
        4) echo "  «$app» ya está en el dock"; return 0 ;;
        0) ;;
        *) return 1 ;;
    esac
    if shell_vivo; then qs_ipc ajuste poner dockFijados " $nueva" >/dev/null
    else python3 - "$CFG/irokai/shell.json" "$nueva" <<'PY'
import json, os, sys
p = sys.argv[1]
try: d = json.load(open(p))
except (OSError, ValueError): d = {}
d["dockFijados"] = json.loads(sys.argv[2])
os.makedirs(os.path.dirname(p), exist_ok=True); t = p + ".irokai-tmp"
json.dump(d, open(t, "w"), ensure_ascii=False, indent=1); os.replace(t, p)
PY
    fi
    echo "  ${c_g}✔${c_r} Dock: $(python3 -c 'import json,sys; print(", ".join(json.loads(sys.argv[1])))' "$nueva")"
}

cmd_apps() { # summary of the matching app themes (all optional)
    local si="${c_v:-}✔${c_r}" no="·"
    echo "${c_b}Apps a juego con Irokai${c_r}  (todo es opcional)"
    printf "  %s %-14s %s\n" "$([ -f "$CFG/code-flags.conf" ] && echo "$si" || echo "$no")" "VS Code" "irokai vscode [es]       ajustes, extensiones y colores de tu estética"
    printf "  %s %-14s %s\n" "$([ -f "$STATE/vscode-fondo-aceptado" ] && echo "$si" || echo "$no")" "  · su fondo" "irokai vscode fondo activar  tu fondo detrás del código (lee el aviso)"
    printf "  %s %-14s %s\n" "$([ -f "$STATE/spotify-tema-aceptado" ] && echo "$si" || echo "$no")" "Spotify" "irokai spotify-tema activar   colores por fondo (Spicetify · lee el aviso)"
    printf "  %s %-14s %s\n" "$([ -f "$STATE/discord-aceptado" ] && echo "$si" || echo "$no")" "Discord" "irokai discord activar        Vesktop con colores en vivo (lee el aviso)"
    printf "  %s %-14s %s\n" "$([ -f "$CFG/systemd/user/irokai-apps.path" ] && echo "$si" || echo "$no")" "Más de 50 apps" "automático: Obsidian, OBS, Telegram, GIMP, LibreOffice, Brave… las que tengas o instales"
    local e; while IFS='|' read -r _ e; do printf "  %s %-14s %s\n" "!" "" "$e"; done < <(python3 "$SHARE/apps_color.py" extras "$CFG/noctalia/config.toml" 2>/dev/null)
    echo
    echo "  Spotify y Discord oficiales funcionan siempre; los temas son extras de la comunidad que"
    echo "  modifican esas apps: por eso se activan a mano y bajo tu responsabilidad."
}
