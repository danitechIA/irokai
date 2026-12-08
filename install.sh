#!/usr/bin/env bash
# ╭──────────────────────────────────────────────────────────────╮
# │  色界 Irokai — instalador                                       │
# │  Para CachyOS (recomendado: edición Hyprland) o Arch + paru.   │
# │  Uso: ./install.sh [--sin-paquetes] [--si] [--con-plasma]      │
# │       [--con-juegos]                                           │
# ╰──────────────────────────────────────────────────────────────╯
set -uo pipefail
IROKAI="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
CFG="${XDG_CONFIG_HOME:-$HOME/.config}"
BIN="$HOME/.local/bin"
APPS="$HOME/.local/share/applications"
PICS="$(xdg-user-dir PICTURES 2>/dev/null)"
if [ -z "$PICS" ] || [ "$PICS" = "$HOME" ]; then   # carpetas de usuario sin configurar
    if [ -d "$HOME/Imágenes" ] || [[ "${LANG:-}" == es* ]]; then PICS="$HOME/Imágenes"; else PICS="$HOME/Pictures"; fi
fi
WALLS="$PICS/Wallpapers"
PAQUETES=1; SI=0; PLASMA=0; JUEGOS=0
SKEL="${IROKAI_SKEL:-/etc/skel}"   # configuración base del sistema (las pruebas la cambian para simular Arch)
for a in "$@"; do case "$a" in --sin-paquetes) PAQUETES=0;; --si|-y) SI=1;; --con-plasma) PLASMA=1;; --con-juegos) JUEGOS=1;; esac; done

r=$'\e[1;31m'; b=$'\e[1m'; d=$'\e[2m'; g=$'\e[1;32m'; y=$'\e[1;33m'; n=$'\e[0m'
paso() { echo; echo "${r}━━${n} ${b}$*${n}"; }
ok()   { echo "   ${g}✔${n} $*"; }
aviso(){ echo "   ${y}!${n} $*"; }
pregunta() { [ "$SI" = 1 ] && return 0; local x; read -rp "   $1 [S/n] " x; [[ -z "$x" || "$x" =~ ^[sSyY] ]]; }
pregunta_no() { [ "$SI" = 1 ] && return 1; local x; read -rp "   $1 [s/N] " x; [[ "$x" =~ ^[sSyY] ]]; }
existe() { command -v "$1" >/dev/null 2>&1; }

cat <<EOF
${r}
   ██╗██████╗  ██████╗ ██╗  ██╗ █████╗ ██╗
   ██║██╔══██╗██╔═══██╗██║ ██╔╝██╔══██╗██║
   ██║██████╔╝██║   ██║█████╔╝ ███████║██║
   ██║██╔══██╗██║   ██║██╔═██╗ ██╔══██║██║
   ██║██║  ██║╚██████╔╝██║  ██╗██║  ██║██║   色界
   ╚═╝╚═╝  ╚═╝ ╚═════╝ ╚═╝  ╚═╝╚═╝  ╚═╝╚═╝${n}
   ${d}Una estética para cada fondo · Hyprland + Irokai Shell${n}
EOF

# ── 0. Comprobaciones y aceptación ────────────────────────────
existe pacman || { echo "Irokai necesita CachyOS u otra distro basada en Arch."; exit 1; }
[ "$(id -u)" -ne 0 ] || { echo "Ejecútalo como tu usuario normal (sin sudo)."; exit 1; }
grep -qi cachyos /etc/os-release || aviso "No estás en CachyOS: puede funcionar en Arch, pero solo está probado en CachyOS."
cat <<EOF

   ${b}Antes de seguir:${n}
   · Irokai modifica la configuración de TU usuario (Hyprland, Quickshell, kitty, fish…).
     Antes de tocar nada guarda una copia, y ${b}uninstall.sh${n} (en la carpeta de Irokai) lo deshace.
   · Los programas se instalan desde los repositorios oficiales de tu sistema y de AUR,
     cada uno con su propia licencia. Lo instalas tú, en tu equipo y bajo tu responsabilidad.
   · Irokai es software libre (GPL-3.0) y se ofrece «tal cual», sin ninguna garantía (lee LICENSE).
     Haz también tus propias copias de lo que te importe.
EOF
pregunta "¿Aceptas y continúas?" || exit 0

# ── ¿Este equipo puede con Irokai? (antes de tocar nada) ──
paso "Comprobando tu equipo"
bash "$IROKAI/share/compatible.sh" "$HOME"
if [ $? = 2 ]; then
    [ "$SI" = 1 ] && { echo "   Este equipo no cumple lo necesario: no se instala nada."; exit 1; }
    pregunta_no "Puede no funcionar. ¿Instalar de todos modos?" || { echo "   No se ha tocado nada."; exit 1; }
fi

# ── Irokai en su sitio fijo ─────────────────────────────────────
# Se usa siempre desde ~/.local/share/irokai/programa, nunca desde la carpeta donde se descomprimió (Descargas):
# si el usuario la borra después, Hyprland se quedaría sin su configuración («module 'config.irokai' not found»).
# Una copia con .git (clon del repo público o la del autor) se usa tal cual: se actualiza con git.
PROGRAMA="$HOME/.local/share/irokai/programa"
if [ ! -d "$IROKAI/.git" ] && [ "$IROKAI" != "$PROGRAMA" ]; then
    mkdir -p "$PROGRAMA" && rsync -a --delete "$IROKAI/" "$PROGRAMA/" 2>/dev/null || { rm -rf "${PROGRAMA:?}"/* && cp -a "$IROKAI/." "$PROGRAMA/"; }
    IROKAI="$PROGRAMA"
    ok "Irokai copiado a $PROGRAMA (ya puedes borrar la carpeta descargada)"
fi

# ── 1. Paquetes ────────────────────────────────────────────────
if [ "$PAQUETES" = 1 ]; then
    paso "1/9 Paquetes del sistema (te pedirá la contraseña)"
    BASE=(hyprland quickshell matugen inter-font ttf-nerd-fonts-symbols wl-clipboard brightnessctl fd libqalculate kitty fish starship fastfetch fzf python ffmpeg imagemagick librsvg mpv wtype mpvpaper
          pipewire wireplumber cava btop eza bat zoxide yazi micro papirus-icon-theme ttf-fantasque-nerd
          noto-fonts-emoji pacman-contrib ocean-sound-theme libnotify wf-recorder wtype paru
          cmatrix tty-clock asciiquarium spotify-launcher
          grim slurp tesseract tesseract-data-spa tesseract-data-eng translate-shell pavucontrol hyprpicker
          cups system-config-printer filelight partitionmanager gamemode)   # gamemode: modo juego automático   # captura, texto de pantalla, imprimir, disco
    LANG=C pacman -Si cachyos-hypr-noctalia >/dev/null 2>&1 && BASE+=(cachyos-hypr-noctalia)
    BASE+=(playerctl uwsm)
    # Japonés: si no hay ya una fuente CJK, solo la de japonés de Adobe (72 MB en vez de los 299 de noto-fonts-cjk; misma letra)
    [ -n "$(fc-list :lang=ja family 2>/dev/null)" ] || BASE+=(adobe-source-han-sans-jp-fonts adobe-source-han-serif-jp-fonts)
    sudo pacman -Sy >/dev/null 2>&1 || true
    # Solo los que están en los repositorios de ESTA distro: si falta uno, «pacman -S» cancelaría todo.
    # Los demás (en Arch/EndeavourOS: paru, mpvpaper…) se instalan desde AUR más abajo.
    faltan=(); de_aur=(); for p in "${BASE[@]}"; do
        pacman -Qq "$p" >/dev/null 2>&1 && continue
        if pacman -Si "$p" >/dev/null 2>&1; then faltan+=("$p"); else de_aur+=("$p"); fi
    done
    if [ ${#faltan[@]} -gt 0 ]; then
        sudo pacman -S --needed --noconfirm "${faltan[@]}" || aviso "Algunos paquetes no se pudieron instalar: ${faltan[*]}"
        systemctl is-enabled cups.socket >/dev/null 2>&1 || sudo systemctl enable --now cups.socket >/dev/null 2>&1   # impresoras
    fi
    # caché de paquetes: paccache (cada semana) deja solo las 3 últimas versiones de cada uno; sin él llega a varios GB
    systemctl is-enabled paccache.timer >/dev/null 2>&1 || sudo systemctl enable --now paccache.timer >/dev/null 2>&1
    ok "sistema base"
    # Sin paru (Arch puro): se compila desde AUR una vez (necesita base-devel y git)
    if ! existe paru && pregunta "¿Instalar paru (para programas de AUR como VS Code y mpvpaper)?"; then
        sudo pacman -S --needed --noconfirm base-devel git >/dev/null 2>&1 && \
        ( t="$(mktemp -d)" && git clone -q --depth 1 https://aur.archlinux.org/paru-bin.git "$t/paru" && cd "$t/paru" && makepkg -si --noconfirm >/dev/null 2>&1 ) \
            && ok "paru instalado" || aviso "No se pudo instalar paru; los programas de AUR quedan para luego"
    fi
    if existe paru && [ ${#de_aur[@]} -gt 0 ]; then
        aur=(); for p in "${de_aur[@]}"; do [ "$p" = paru ] || aur+=("$p"); done
        [ ${#aur[@]} -eq 0 ] || paru -S --needed --noconfirm --skipreview "${aur[@]}" || aviso "De AUR no se pudo: ${aur[*]}"
    fi
    if existe paru; then
        paso "2/9 Programas de AUR: Visual Studio Code y extras"
        echo "   ${d}Visual Studio Code se descarga de Microsoft y se usa bajo su licencia (https://code.visualstudio.com/license).${n}"
        paru -S --needed --noconfirm --skipreview visual-studio-code-bin maplemono-nf-unhinted cbonsai pipes.sh papirus-folders \
            || aviso "Algún paquete de AUR falló; puedes reintentarlo luego con: paru -S visual-studio-code-bin"
        ok "AUR"
    else
        aviso "Sin paru no se puede instalar desde AUR (VS Code, Spicetify). Instálalo con: sudo pacman -S paru"
    fi
    # Esfera de música: plugin de la comunidad (GPL-3.0), compilado aquí desde su código (share/esfera_instalar.sh)
    echo "   ${d}Esfera de música: se compila desde su código (GPL-3.0, de BiparJoy). Tarda alrededor de un minuto.${n}"
    bash "$IROKAI/share/esfera_instalar.sh" && ok "esfera de música" \
        || aviso "No se pudo compilar la esfera de música: tendrás la bola de anillos (todo lo demás funciona igual)"
    if [ "$PLASMA" = 1 ] || pregunta_no "¿Instalar también KDE Plasma como segundo escritorio (≈1 GB)?"; then
        sudo pacman -S --needed --noconfirm plasma-meta konsole ark gwenview okular && ok "KDE Plasma (elígelo al iniciar sesión)"
    fi
    if [ "$JUEGOS" = 1 ] || pregunta_no "¿Instalar el pack de juegos (Steam, Lutris, Heroic, MangoHud, GameMode)? Luego también: irokai juegos instalar"; then
        bash "$IROKAI/share/pack_juegos.sh" || aviso "El pack de juegos no se instaló entero: «irokai juegos instalar» lo reintenta"
    fi
else
    paso "1-2/9 Paquetes: omitido (--sin-paquetes)"
fi

# ── 3. Copia de seguridad ─────────────────────────────────────
paso "3/9 Copia de seguridad de tu configuración"
COPIA="$HOME/.local/share/irokai/copias/$(date +%Y%m%d-%H%M%S).tar.gz"
mkdir -p "$(dirname "$COPIA")"
mkdir -p "$CFG"
( cd "$CFG" && tar czf "$COPIA" --ignore-failed-read hypr fish kitty fastfetch starship.toml cava noctalia Code/User/settings.json spicetify spotify-launcher.conf code-flags.conf 2>/dev/null ) || true
ok "guardada en $COPIA"

# ── 4. Base de Hyprland y Noctalia (de CachyOS) si falta ──────
paso "4/9 Configuración base"
for d in hypr noctalia kitty btop gtk-3.0 gtk-4.0 qt6ct uwsm; do
    if [ ! -e "$CFG/$d" ] && [ -e "$SKEL/.config/$d" ]; then
        if cp -r "$SKEL/.config/$d" "$CFG/$d"; then ok "base de $d copiada de tu sistema"; else aviso "no se pudo copiar la base de $d"; fi
    fi
done
# Sin configuración de Hyprland (Arch, EndeavourOS…): la base propia de Irokai, con la misma estructura que la de CachyOS
if [ ! -f "$CFG/hypr/hyprland.lua" ]; then
    if [ -f "$CFG/hypr/hyprland.conf" ] && grep -qv '^\s*#' "$CFG/hypr/hyprland.conf" 2>/dev/null && [ "$SI" != 1 ]; then
        aviso "Tienes una configuración antigua (hyprland.conf). Irokai usa la nueva en Lua (Hyprland ≥ 0.55);"
        aviso "la tuya queda guardada en la copia de seguridad."
    fi
    mkdir -p "$CFG/hypr/config"
    cp -n "$IROKAI/share/base-hypr/hyprland.lua" "$CFG/hypr/hyprland.lua"
    cp -n "$IROKAI/share/base-hypr/config/"*.lua "$CFG/hypr/config/"
    ok "configuración base de Hyprland de Irokai (tu sistema no traía una)"
fi

# ── 5. Comandos ───────────────────────────────────────────────
paso "5/9 Comandos (irokai, fondo, estilo, menu, animado, pantallas)"
mkdir -p "$BIN"
for c in irokai fondo estilo menu animado fondo-animado; do ln -sfn "$IROKAI/bin/irokai" "$BIN/$c"; done
ln -sfn "$IROKAI/bin/pantallas" "$BIN/pantallas"
chmod +x "$IROKAI/bin/"* "$IROKAI/install.sh" "$IROKAI/uninstall.sh"
ok "comandos en $BIN"

# ── 6. Hyprland ───────────────────────────────────────────────
paso "6/9 Hyprland: estéticas, animaciones, sonidos, atajos y pantallas"
H="$CFG/hypr"; HC="$H/config"; mkdir -p "$HC/irokai"
ln -sfn "$IROKAI/config/hypr/irokai.lua"        "$HC/irokai.lua"
ln -sfn "$IROKAI/config/hypr/irokai-atajos.lua" "$HC/irokai-atajos.lua"
DISTRIB="$(localectl status 2>/dev/null | awk -F': ' '/X11 Layout/{print $2}')"
python3 - "$H/hyprland.lua" "$HC" "${DISTRIB:-us}" <<'PY'
import sys, re, os
p, hc, distrib = sys.argv[1], sys.argv[2], sys.argv[3]
def editar(ruta, f):
    if os.path.exists(ruta):
        s = open(ruta, encoding="utf-8").read(); open(ruta, "w", encoding="utf-8").write(f(s))
bloque = '''
-- 色界 Irokai: estética, animaciones, sonidos y atajos
require("config.irokai")

-- For Noctalia Color templates
-- Colores del tema (Noctalia) + acento de la estética activa (Irokai)
if pcall(require, "noctalia") then
    require("noctalia").apply_theme()
    local c = require("noctalia").colors
    hl.config({ general = { col = { active_border = { colors = { c.primary, c.secondary }, angle = 45 } } } })
end
'''
def principal(s):
    s = re.sub(r'\n-- 色界 Irokai.*?require\("config\.irokai"\)\n', '\n', s, flags=re.S)
    s = re.sub(r'\n(?:--[^\n]*\n)*if pcall\(require, "noctalia"\) then\n.*?\nend\n?', '\n', s, flags=re.S)
    s = re.sub(r'\n(?:--\s*For Noctalia Color templates\n)?require\("noctalia"\)\.apply_theme\(\)\n?', '\n', s)
    return s.rstrip() + "\n" + bloque
editar(p, principal)

def arranque(t):
    t = re.sub(r'\n\s*hl\.exec_cmd\("sleep 2 && ~/\.local/bin/fondo-animado restaurar"\)', '', t)
    if "irokai _arranque" not in t:
        extra = ""
        if "pantallas restaurar" not in t:
            extra += '    hl.exec_cmd("sleep 1 && ~/.local/bin/pantallas restaurar")\n'
        extra += '    hl.exec_cmd("sleep 2 && ~/.local/bin/irokai _arranque")\n'
        t = re.sub(r'(hl\.exec_cmd\("(?:noctalia|~/\.local/bin/irokai _noctalia(?: \|\| noctalia)?)"\)\n)', lambda m: m.group(1) + extra, t, count=1)
    # Noctalia arranca con la misma gráfica que el escritorio (no abre la NVIDIA y esta puede dormirse)
    # «|| noctalia»: si Irokai fallara (actualización a medias, error), la barra arranca igual
    t = t.replace('hl.exec_cmd("noctalia")', 'hl.exec_cmd("~/.local/bin/irokai _noctalia || noctalia")')
    t = t.replace('hl.exec_cmd("~/.local/bin/irokai _noctalia")', 'hl.exec_cmd("~/.local/bin/irokai _noctalia || noctalia")')
    return t
editar(os.path.join(hc, "autostart.lua"), arranque)

def atajos(t):
    t = re.sub(r'\nhl\.bind\(mainMod \.\. " \+ (ALT|CONTROL) \+ W",.*fondo-animado.*', '', t)
    t = re.sub(r'\nhl\.bind\(mainMod \.\. " \+ F8",.*pantallas.*', '', t)
    t = re.sub(r'\nhl\.bind\("XF86Display",.*pantallas.*', '', t)
    # Super+Shift+S = captura (como Windows): quitamos el «cajón» (scratchpad) que usaba esas teclas
    t = re.sub(r'\nhl\.bind\(mainMod \.\. " \+ SHIFT \+ S",\s*hl\.dsp\.window\.move\(\{ workspace = "special" \}\)\)', '', t)
    t = re.sub(r'\nhl\.bind\(mainMod \.\. " \+ S",\s*hl\.dsp\.workspace\.toggle_special\(\)\)', '', t)
    for d in ("up", "down"):
        t = t.replace(f'hl.dsp.exec_cmd(noctCall .. "volume-{d}")', f'hl.dsp.exec_cmd(noctCall .. "volume-{d} && ~/.local/bin/irokai _evento volumen")')
    return t
editar(os.path.join(hc, "binds.lua"), atajos)

# Escritorios: solo el 1 es el «predeterminado» de la pantalla (si lo son el 1, 2 y 3 a la vez,
# Hyprland duda al cambiar de escritorio o reconectar el monitor)
editar(os.path.join(hc, "workspaces.lua"),
       lambda t: re.sub(r'(?m)^(hl\.workspace_rule\(\{ workspace = "[2-9]", monitor = MONITOR1), default = true,', r'\1,', t))

def monitores(t):
    t = t.replace('mode      = "preferred",\n    position  = "auto",', 'mode      = "highrr",\n    position  = "auto",', 1)
    if "config.pantallas" not in t:
        # los eventos de conectar/desconectar los atiende irokai.lua (un solo manejador, en orden)
        t += '\n-- Modo y posición de pantallas: los cambia el comando «pantallas» (Super+Alt+P)\npcall(require, "config.pantallas")\n'
    return t
editar(os.path.join(hc, "monitors.lua"), monitores)

def teclado(t):   # el idioma del teclado del sistema + inglés como segundo (Alt+Shift)
    if "kb_layout" in t: return t
    capas = distrib if distrib.startswith("us") else f"{distrib},us"
    return t.replace("input = {", f'input = {{\n        kb_layout = "{capas}",\n        kb_options = "grp:alt_shift_toggle",\n        numlock_by_default = true,', 1)
editar(os.path.join(hc, "inputs.lua"), teclado)
PY
ok "integrado sin pisar tus atajos (copia en $COPIA)"

# ── 7. Irokai Shell: el escritorio de Irokai (barra, dock, avisos, paneles, widgets, bloqueo) ──
paso "7/9 Irokai Shell: barra, dock, avisos, paneles, widgets y bloqueo"
# Quickshell carga «irokai» desde ~/.config/quickshell/irokai → el shell que viene con Irokai
mkdir -p "$CFG/quickshell"; ln -sfn "$IROKAI/shell" "$CFG/quickshell/irokai"
# Ajustes del shell de serie (solo si no hay: no se pisa lo del usuario). Escritura atómica: el shell vigila el archivo
mkdir -p "$CFG/irokai"
if [ ! -f "$CFG/irokai/shell.json" ]; then
    printf '{\n "dockFijados": ["firefox", "kitty", "org.kde.dolphin", "code", "spotify-launcher"],\n "barraPosicion": "arriba",\n "efectos": "auto"\n}\n' > "$CFG/irokai/shell.json.tmp"
    mv -f "$CFG/irokai/shell.json.tmp" "$CFG/irokai/shell.json"
fi
"$IROKAI/bin/irokai" _gamemode-ini 2>/dev/null || true          # modo juego automático al abrir un juego (si está GameMode)
# Apps a juego: las plantillas de la comunidad se descargan en este equipo (no van en Irokai)
( python3 "$IROKAI/share/plantillas_apps.py" descargar >/dev/null 2>&1 & )
# Monitor del sistema: uso REAL de la GPU Intel (contadores del motor 3D, como el Administrador de tareas)
if lspci 2>/dev/null | grep -iE 'vga|3d' | grep -qi intel; then
    sudo pacman -S --needed --noconfirm intel-gpu-tools >/dev/null 2>&1 && sudo setcap cap_perfmon=ep /usr/bin/intel_gpu_top 2>/dev/null
    sudo install -Dm644 "$IROKAI/share/pacman/irokai-intel-gpu-top.hook" /etc/pacman.d/hooks/irokai-intel-gpu-top.hook 2>/dev/null || true
    # (el medidor lo arranca el escritorio solo mientras se ve el monitor del sistema: sin servicio encendido todo el día)
fi
# Bordes de Hyprland con los colores del fondo al instante (sin recargar Hyprland)
mkdir -p "$CFG/systemd/user"; cp "$IROKAI/share/systemd/irokai-bordes.path" "$IROKAI/share/systemd/irokai-bordes.service" "$CFG/systemd/user/"
systemctl --user daemon-reload 2>/dev/null && systemctl --user enable --now irokai-bordes.path >/dev/null 2>&1 || true
# Apps a juego: al instalar o quitar una app, se repinta con el fondo
cp "$IROKAI/share/systemd/irokai-apps.path" "$IROKAI/share/systemd/irokai-apps.service" "$CFG/systemd/user/"
systemctl --user daemon-reload 2>/dev/null && systemctl --user enable --now irokai-apps.path >/dev/null 2>&1 || true
"$IROKAI/bin/irokai" _instalar-extras >/dev/null 2>&1 || true
# Archivos y carpetas a juego (apps KDE en vivo, carpetas Papirus del color del fondo)
if pacman -Q plasma-integration >/dev/null 2>&1 && [ -f "$CFG/uwsm/env" ]; then
    sed -i 's/^export QT_QPA_PLATFORMTHEME=.*/export QT_QPA_PLATFORMTHEME="kde"   # Irokai: apps KDE cambian de color en vivo/' "$CFG/uwsm/env"
fi
existe kwriteconfig6 && kwriteconfig6 --file kdeglobals --group Icons --key Theme Papirus-Dark
mkdir -p "$CFG/cava"; [ -f "$CFG/cava/config" ] || cp "$IROKAI/config/cava/config" "$CFG/cava/config"
mkdir -p "$CFG/mpv"; [ -f "$CFG/mpv/mpv.conf" ] || cp "$IROKAI/config/mpv/mpv.conf" "$CFG/mpv/mpv.conf"
existe xdg-mime && xdg-mime default mpv.desktop video/mp4 video/x-matroska video/webm video/quicktime 2>/dev/null
# Si estamos dentro de Hyprland: Noctalia se para (sigue instalado: sirve para volver a 2.x) y arranca Irokai Shell
if [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then
    pkill -x noctalia 2>/dev/null || true
    ( setsid "$IROKAI/bin/irokai" _escritorio >/dev/null 2>&1 & )
fi
ok "barra, dock, avisos, paneles, widgets y pantalla de bloqueo de Irokai"

# ── 8. Terminal, apps y lanzador ──────────────────────────────
paso "8/9 Terminal, VS Code, Spotify y lanzador de apps"
mkdir -p "$CFG/fish/conf.d" "$CFG/fastfetch" "$CFG/kitty" "$APPS" "$CFG/Code/User"
ln -sfn "$IROKAI/config/fish/irokai.fish" "$CFG/fish/conf.d/irokai.fish"
if [ "$SI" != 1 ] && existe fish && [ "$(basename "${SHELL:-}")" != fish ] && pregunta "¿Usar fish como terminal por defecto? (te pedirá la contraseña)"; then
    chsh -s "$(command -v fish)" || aviso "No se pudo cambiar; hazlo luego con: chsh -s $(command -v fish)"
fi
for par in "starship.toml:starship.toml" "kitty/kitty.conf:kitty/kitty.conf" "fastfetch/config.jsonc:fastfetch/config.jsonc"; do
    o="${par%%:*}"; dst="$CFG/${par#*:}"
    [ -f "$dst" ] && ! grep -q "palettes.irokai\|おかえり\|themes/noctalia.conf" "$dst" && cp "$dst" "$dst.antes-de-irokai"
    cp "$IROKAI/config/$o" "$dst"
done
[ -f "$CFG/kitty/themes/noctalia.conf" ] || { mkdir -p "$CFG/kitty/themes"; : > "$CFG/kitty/themes/noctalia.conf"; }
# VS Code: ajustes, extensión de iconos y Wayland
[ -f "$CFG/Code/User/settings.json" ] || cp "$IROKAI/config/vscode/settings.json" "$CFG/Code/User/settings.json"
# lo que tuviera el usuario se guarda (una vez) y el desinstalador lo devuelve
copia_previa() { [ -f "$2" ] && ! cmp -s "$1" "$2" && [ ! -e "$2.antes-de-irokai" ] && cp "$2" "$2.antes-de-irokai"; cp "$1" "$2"; }
copia_previa "$IROKAI/config/vscode/code-flags.conf" "$CFG/code-flags.conf"
# extensiones gratuitas (licencia MIT): iconos de archivos y errores en línea
if existe code; then
    for ext in PKief.material-icon-theme usernamehw.errorlens; do code --install-extension "$ext" --force >/dev/null 2>&1; done
    ok "VS Code configurado (iconos Material, Error Lens y colores de tu estética)"
fi
# Spotify oficial (spotify-launcher) con Wayland. El tema a juego es OPCIONAL y lo activa el usuario:
copia_previa "$IROKAI/config/spotify/spotify-launcher.conf" "$CFG/spotify-launcher.conf"
ok "Spotify oficial instalado. Tema a juego opcional: «irokai spotify-tema activar» (lee el aviso antes)"
for f in "$IROKAI"/share/applications/*.desktop; do
    sed -e "s|Exec=irokai |Exec=$BIN/irokai |; s|-e irokai |-e $BIN/irokai |" "$f" > "$APPS/$(basename "$f")"
done
existe update-desktop-database && update-desktop-database "$APPS" 2>/dev/null
# GTK oscuro e iconos Papirus
existe gsettings && { gsettings set org.gnome.desktop.interface color-scheme prefer-dark; gsettings set org.gnome.desktop.interface icon-theme Papirus-Dark; }
existe papirus-folders && papirus-folders -C red --theme Papirus-Dark >/dev/null 2>&1
ok "fish, starship, fastfetch, kitty, lanzador (Super+Espacio → «Irokai»), iconos Papirus"

# ── 9. Fondos ─────────────────────────────────────────────────
paso "9/9 Fondos"
mkdir -p "$WALLS" "$CFG/irokai"
echo "   Generando los fondos originales de Irokai (arte propio, ~1-3 min)…"
python3 "$IROKAI/share/originales/generar.py" "$WALLS" | tail -3
[ -d /usr/share/wallpapers/cachyos-wallpapers ] && mkdir -p "$WALLS/cachyos" && cp -n /usr/share/wallpapers/cachyos-wallpapers/*.{png,jpg} "$WALLS/cachyos/" 2>/dev/null
"$BIN/irokai" estado >/dev/null 2>&1   # crea ~/.config/irokai/irokai.conf
sed -i "s|^WALLPAPERS=.*|WALLPAPERS=\"$WALLS\"   # carpeta de fondos (una subcarpeta por categoría)|" "$CFG/irokai/irokai.conf"
ok "$(find "$WALLS" -type f | wc -l) fondos en $WALLS"
cat <<EOF

   ${b}Packs de la comunidad (opcional):${n} colecciones públicas de GitHub con más fondos.
   Son ${b}contenido de terceros${n}: Irokai solo te ayuda a descargarlos tú, para tu uso personal.
EOF
if pregunta_no "¿Descargarlos ahora? (también puedes hacerlo luego con «irokai fondos descargar»)"; then
    "$BIN/irokai" fondos descargar
fi

# ── Método de entrada ─────────────────────────────────────────
# fcitx5 sin japonés activado solo duplica el idioma en la barra: no arranca (irokai-japones lo activa)
if [ -f /etc/xdg/autostart/org.fcitx.Fcitx5.desktop ] && ! grep -q mozc "$CFG/fcitx5/profile" 2>/dev/null; then
    mkdir -p "$CFG/autostart"
    printf '[Desktop Entry]\nType=Application\nName=Fcitx 5\nHidden=true\n' > "$CFG/autostart/org.fcitx.Fcitx5.desktop"
fi

# ── Gráficas: el escritorio solo abre la integrada (la NVIDIA puede dormirse) ──
"$BIN/irokai" _env-graficas
# Portátiles Intel+NVIDIA: el controlador puede traer desactivado el apagado automático («Runtime D3 status: Disabled»)
# y la NVIDIA se queda encendida siempre aunque nadie la use. Se activa (lo que recomienda NVIDIA); se nota al reiniciar.
if grep -qs 'Runtime D3 status: *Disabled' /proc/driver/nvidia/gpus/*/power && lspci 2>/dev/null | grep -iE 'vga|3d' | grep -qi intel \
    && compgen -G '/sys/class/power_supply/BAT*' >/dev/null \
    && { paso "Ahorro de batería de la NVIDIA"; echo "   Tu NVIDIA se queda encendida aunque no la uses. Para que se apague sola hay que tocar el arranque del sistema (pide tu contraseña; se nota al reiniciar)."; pregunta "¿Activarlo?"; }; then
    printf '# Irokai: la NVIDIA se apaga sola cuando no se usa (portátiles con Intel+NVIDIA)\noptions nvidia NVreg_DynamicPowerManagement=0x02\n' \
        | sudo tee /etc/modprobe.d/irokai-nvidia-energia.conf >/dev/null && {
        # con Limine (CachyOS) hay que regenerar con su herramienta: «mkinitcpio -P» no copia el arranque a donde lo lee
        if command -v limine-mkinitcpio >/dev/null; then sudo limine-mkinitcpio >/dev/null 2>&1
        elif command -v mkinitcpio >/dev/null; then sudo mkinitcpio -P >/dev/null 2>&1
        elif command -v dracut >/dev/null; then sudo dracut --regenerate-all -f >/dev/null 2>&1; fi; } \
        && ok "La NVIDIA se apagará sola tras reiniciar" \
        || aviso "No se pudo preparar el arranque para la NVIDIA: seguirá encendida. Irokai funciona igual; cuéntalo en soporte si te gasta mucha batería."
fi

# ── Primera estética ──────────────────────────────────────────
"$BIN/irokai" _arranque >/dev/null 2>&1
if [ ! -f "$HOME/.local/state/irokai/estilo" ]; then
    "$BIN/irokai" estilo samurai >/dev/null 2>&1
    # fondo de bienvenida: el de la marca (rojo, 色界), a juego con Samurái
    [ -f "$WALLS/irokai/irokai-irokai-1.png" ] && "$BIN/irokai" fondo "$WALLS/irokai/irokai-irokai-1.png" >/dev/null 2>&1
fi

# ── Cómo se entra en Irokai ──
# Sin pantalla de inicio de sesión (Arch mínimo) nada arrancaría Hyprland: se ofrece arrancarlo al entrar en la TTY 1.
ENTRAR="Cierra sesión y vuelve a entrar para que todo arranque solo."
if ! bash "$IROKAI/share/entrar_tty.sh" hay-pantalla; then
    paso "Entrar en Irokai"
    echo "   No tienes pantalla de inicio de sesión: entras escribiendo tu usuario en la pantalla de texto."
    if pregunta "¿Arrancar Irokai solo al entrar en la primera pantalla de texto (Ctrl+Alt+F1)?"; then
        bash "$IROKAI/share/entrar_tty.sh" activar "$HOME" && ok "Al entrar en la TTY 1, Irokai arranca solo (si falla, vuelves a la terminal)"
        ENTRAR="Reinicia y entra con tu usuario en la primera pantalla de texto: Irokai arranca solo."
    else
        ENTRAR="Para arrancarlo, entra en una pantalla de texto y escribe: uwsm start hyprland.desktop"
    fi
elif [ "${XDG_CURRENT_DESKTOP:-}" != Hyprland ]; then
    ENTRAR="Cierra sesión y, en la pantalla de inicio, elige la sesión «Hyprland» (la de uwsm si sale) para entrar en Irokai."
fi

cat <<EOF

${g}  ✔ Irokai instalado.${n}  $ENTRAR

   ${b}Super + M${n}   menú con todo           ${b}Super + Y${n}   elegir estética
   ${b}Super + N${n}   siguiente fondo         ${b}Super + H${n}   ver todos los atajos
   ${b}Super + Alt + G${n} guía                ${b}Super + I${n}   ajustes
   ${b}Super + Shift + S${n} captura          ${b}Super + Shift + E${n} mover widgets

   ${b}Añade tus fondos:${n} «fondo añadir <imagen>» o cópialos en $WALLS/mios
   ${b}Más fondos:${n} «irokai fondos packs» (colecciones) · «irokai fondos buscar <tema>»
   ${b}Apps a juego (opcional):${n} «irokai apps» → VS Code, Spotify y Discord

   Desinstalar: $IROKAI/uninstall.sh
EOF
