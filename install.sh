#!/usr/bin/env bash
# 色界 Irokai installer, for CachyOS (Hyprland edition recommended) or Arch with paru.
# Experimental: Fedora, Debian/Ubuntu and openSUSE (share/distro.sh).
#
# Usage: ./install.sh [--sin-paquetes] [--si] [--con-plasma] [--con-juegos]
set -uo pipefail
IROKAI="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
CFG="${XDG_CONFIG_HOME:-$HOME/.config}"
BIN="$HOME/.local/bin"
APPS="$HOME/.local/share/applications"
PICS="$(xdg-user-dir PICTURES 2>/dev/null)"
if [ -z "$PICS" ] || [ "$PICS" = "$HOME" ]; then   # XDG user dirs not set up
    if [ -d "$HOME/Imágenes" ] || [[ "${LANG:-}" == es* ]]; then PICS="$HOME/Imágenes"; else PICS="$HOME/Pictures"; fi
fi
WALLS="$PICS/Wallpapers"
PAQUETES=1; SI=0; PLASMA=0; JUEGOS=0
SKEL="${IROKAI_SKEL:-/etc/skel}"   # system skeleton config (tests point this elsewhere to simulate plain Arch)
for a in "$@"; do case "$a" in --sin-paquetes) PAQUETES=0;; --si|-y) SI=1;; --con-plasma) PLASMA=1;; --con-juegos) JUEGOS=1;; esac; done

r=$'\e[1;31m'; b=$'\e[1m'; d=$'\e[2m'; g=$'\e[1;32m'; y=$'\e[1;33m'; n=$'\e[0m'
source "$IROKAI/share/idioma.sh"   # t(): the same texts in English when the system is not in Spanish
paso() { echo; echo "${r}━━${n} ${b}$(t "$@")${n}"; }
ok()   { echo "   ${g}✔${n} $(t "$@")"; }
aviso(){ echo "   ${y}!${n} $(t "$@")"; }
di()   { echo "   $(t "$@")"; }
if [ "$IDIOMA" = en ]; then s_n="[Y/n]"; n_s="[y/N]"; else s_n="[S/n]"; n_s="[s/N]"; fi
pregunta() { [ "$SI" = 1 ] && return 0; local x; read -rp "   $(t "$@") $s_n " x; [[ -z "$x" || "$x" =~ ^[sSyY] ]]; }
pregunta_no() { [ "$SI" = 1 ] && return 1; local x; read -rp "   $(t "$@") $n_s " x; [[ "$x" =~ ^[sSyY] ]]; }
existe() { command -v "$1" >/dev/null 2>&1; }

cat <<EOF
${r}
   ██╗██████╗  ██████╗ ██╗  ██╗ █████╗ ██╗
   ██║██╔══██╗██╔═══██╗██║ ██╔╝██╔══██╗██║
   ██║██████╔╝██║   ██║█████╔╝ ███████║██║
   ██║██╔══██╗██║   ██║██╔═██╗ ██╔══██║██║
   ██║██║  ██║╚██████╔╝██║  ██╗██║  ██║██║   色界
   ╚═╝╚═╝  ╚═╝ ╚═════╝ ╚═╝  ╚═╝╚═╝  ╚═╝╚═╝${n}
   ${d}$(t "Una estética para cada fondo · Hyprland + Irokai Shell")${n}
EOF

# ── 0. Checks and consent ─────────────────────────────────────
source "$IROKAI/share/distro.sh"; FAMILIA="$(distro_familia)"
[ "$(id -u)" -ne 0 ] || { di "Ejecútalo como tu usuario normal (sin sudo)."; exit 1; }
if [ "$FAMILIA" != arch ]; then aviso "Irokai fuera de Arch es EXPERIMENTAL: el escritorio funciona, pero lo hemos probado mucho menos que en CachyOS."
    [ "$FAMILIA" != otra ] || di "En tu distro los programas los instalas tú; Irokai te dice cuáles faltan antes de tocar nada."
else grep -qi cachyos /etc/os-release || aviso "No estás en CachyOS: puede funcionar en Arch, pero solo está probado en CachyOS."; fi
if [ "$IDIOMA" = en ]; then cat <<EOF

   ${b}Before you go on:${n}
   · ${b}Irokai 3 is in BETA: it may contain bugs.${n} If you find one, tell us on Discord
     or with «irokai soporte», so we can fix it for everyone.
   · Irokai counts active users with a random number and none of your data. Turn it off with: ${b}irokai privacidad off${n}
   · Irokai changes YOUR user's configuration (Hyprland, Quickshell, kitty, fish…).
     It saves a copy before touching anything, and ${b}uninstall.sh${n} (in the Irokai folder) undoes it.
   · Programs are installed from your system's official repositories and from the AUR,
     each under its own licence. You install them, on your machine and at your own risk.
   · Irokai is free software (GPL-3.0), provided “as is”, with no warranty (see LICENSE).
     Keep your own copies of anything that matters to you.
EOF
else cat <<EOF

   ${b}Antes de seguir:${n}
   · ${b}Irokai 3 está en BETA: puede contener errores.${n} Si ves alguno, cuéntalo en el Discord
     (irokai comunidad) o con «irokai soporte». Así lo arreglamos para todos.
   · Irokai cuenta usuarios activos con un número aleatorio, sin datos tuyos. Desactívalo con: ${b}irokai privacidad off${n}
   · Irokai modifica la configuración de TU usuario (Hyprland, Quickshell, kitty, fish…).
     Antes de tocar nada guarda una copia, y ${b}uninstall.sh${n} (en la carpeta de Irokai) lo deshace.
   · Los programas se instalan desde los repositorios oficiales de tu sistema y de AUR,
     cada uno con su propia licencia. Lo instalas tú, en tu equipo y bajo tu responsabilidad.
   · Irokai es software libre (GPL-3.0) y se ofrece «tal cual», sin ninguna garantía (lee LICENSE).
     Haz también tus propias copias de lo que te importe.
EOF
fi
pregunta "¿Aceptas y continúas?" || exit 0

# ── Can this machine run Irokai? (checked before touching anything) ──
paso "Comprobando tu equipo"
bash "$IROKAI/share/compatible.sh" "$HOME"
if [ $? = 2 ]; then
    [ "$SI" = 1 ] && { di "Este equipo no cumple lo necesario: no se instala nada."; exit 1; }
    pregunta_no "Puede no funcionar. ¿Instalar de todos modos?" || { di "No se ha tocado nada."; exit 1; }
fi

# ── Install location ─────────────────────────────────────────
# Irokai always runs from ~/.local/share/irokai/programa, never from the folder it was unpacked in (Downloads):
# if that folder gets deleted later, Hyprland loses its config ("module 'config.irokai' not found").
# A git checkout (a clone of the public repo) is used in place and updated with git.
PROGRAMA="$HOME/.local/share/irokai/programa"
if [ ! -d "$IROKAI/.git" ] && [ "$IROKAI" != "$PROGRAMA" ]; then
    mkdir -p "$PROGRAMA" && rsync -a --delete "$IROKAI/" "$PROGRAMA/" 2>/dev/null || { rm -rf "${PROGRAMA:?}"/* && cp -a "$IROKAI/." "$PROGRAMA/"; }
    IROKAI="$PROGRAMA"
    ok "Irokai copiado a {} (ya puedes borrar la carpeta descargada)" "$PROGRAMA"
fi

# ── 1. Packages ───────────────────────────────────────────────
if [ "$PAQUETES" = 1 ] && [ "$FAMILIA" != arch ]; then
    paso "1-2/9 Paquetes de tu distro (te pedirá la contraseña)"
    distro_instalar || { di "No se ha tocado tu configuración."; exit 1; }
elif [ "$PAQUETES" = 1 ]; then
    paso "1/9 Paquetes del sistema (te pedirá la contraseña)"
    BASE=(hyprland quickshell matugen inter-font ttf-nerd-fonts-symbols wl-clipboard brightnessctl fd libqalculate kitty fish starship fastfetch fzf python ffmpeg imagemagick librsvg mpv mpvpaper
          pipewire wireplumber cava btop eza bat zoxide yazi micro papirus-icon-theme adw-gtk-theme ttf-fantasque-nerd
          noto-fonts-emoji pacman-contrib ocean-sound-theme libnotify wf-recorder wtype paru
          cmatrix tty-clock asciiquarium spotify-launcher
          grim slurp tesseract tesseract-data-spa tesseract-data-eng translate-shell pavucontrol hyprpicker
          cups system-config-printer filelight partitionmanager gamemode)   # gamemode starts automatically with games; the rest: screenshots, OCR, printing, disks
    LANG=C pacman -Si cachyos-hypr-noctalia >/dev/null 2>&1 && BASE+=(cachyos-hypr-noctalia)
    BASE+=(playerctl uwsm)
    # Japanese: if there is no CJK font yet, only Adobe's Japanese one (72 MB instead of 299 MB for noto-fonts-cjk; same typeface)
    [ -n "$(fc-list :lang=ja family 2>/dev/null)" ] || BASE+=(adobe-source-han-sans-jp-fonts adobe-source-han-serif-jp-fonts)
    # New packages on top of an old system break it (Arch does not support partial upgrades): the whole system goes first
    if pregunta "¿Actualizar antes el sistema? (recomendado: sin eso, un programa nuevo puede no abrirse)"; then
        sudo pacman -Syu --noconfirm || aviso "No se pudo actualizar el sistema; sigo con lo que hay"
    else sudo pacman -Sy >/dev/null 2>&1 || true; fi
    # Only packages that exist in THIS distro's repos: a single missing one makes "pacman -S" abort everything.
    # The rest (paru, mpvpaper… on Arch/EndeavourOS) come from the AUR further down.
    faltan=(); de_aur=(); for p in "${BASE[@]}"; do
        pacman -Qq "$p" >/dev/null 2>&1 && continue
        if pacman -Si "$p" >/dev/null 2>&1; then faltan+=("$p"); else de_aur+=("$p"); fi
    done
    if [ ${#faltan[@]} -gt 0 ]; then
        sudo pacman -S --needed --noconfirm "${faltan[@]}" || aviso "Algunos paquetes no se pudieron instalar: {}" "${faltan[*]}"
        systemctl is-enabled cups.socket >/dev/null 2>&1 || sudo systemctl enable --now cups.socket >/dev/null 2>&1   # printers
    fi
    # package cache: paccache runs weekly and keeps the last 3 versions of each package; without it the cache grows to several GB
    systemctl is-enabled paccache.timer >/dev/null 2>&1 || sudo systemctl enable --now paccache.timer >/dev/null 2>&1
    ok "sistema base"
    # No paru (plain Arch): build it from the AUR once (needs base-devel and git)
    # AUR is only used for a fixed list, and only while each package keeps its known maintainer (share/aur_seguro.sh)
    aur_ok() { "$IROKAI/share/aur_seguro.sh" "$@" 2> >(sed "s/^/   ${y}!${n} AUR: /" >&2); }
    if ! existe paru && [ -n "$(aur_ok paru-bin)" ] && pregunta "¿Instalar paru (para programas de AUR como VS Code y mpvpaper)?"; then
        sudo pacman -S --needed --noconfirm base-devel git >/dev/null 2>&1 && \
        ( t="$(mktemp -d)" && git clone -q --depth 1 https://aur.archlinux.org/paru-bin.git "$t/paru" && cd "$t/paru" && makepkg -si --noconfirm >/dev/null 2>&1 ) \
            && ok "paru instalado" || aviso "No se pudo instalar paru; los programas de AUR quedan para luego"
    fi
    if existe paru && [ ${#de_aur[@]} -gt 0 ]; then
        aur=(); for p in "${de_aur[@]}"; do [ "$p" = paru ] || aur+=("$p"); done
        mapfile -t aur < <([ ${#aur[@]} -eq 0 ] || aur_ok "${aur[@]}")
        [ ${#aur[@]} -eq 0 ] || paru -S --needed --noconfirm --skipreview "${aur[@]}" || aviso "De AUR no se pudo: {}" "${aur[*]}"
    fi
    if existe paru; then
        paso "2/9 Programas de AUR: Visual Studio Code y extras"
        di "Visual Studio Code se descarga de Microsoft y se usa bajo su licencia (https://code.visualstudio.com/license)."
        mapfile -t aur < <(aur_ok visual-studio-code-bin maplemono-nf-unhinted cbonsai pipes.sh papirus-folders)
        [ ${#aur[@]} -eq 0 ] || paru -S --needed --noconfirm --skipreview "${aur[@]}" \
            || aviso "Algún paquete de AUR falló; puedes reintentarlo luego con: paru -S visual-studio-code-bin"
        ok "AUR"
    else
        aviso "Sin paru no se puede instalar desde AUR (VS Code, Spicetify). Instálalo con: sudo pacman -S paru"
    fi
    if [ "$PLASMA" = 1 ] || pregunta_no "¿Instalar también KDE Plasma como segundo escritorio (≈1 GB)?"; then
        sudo pacman -S --needed --noconfirm plasma-meta konsole ark gwenview okular && ok "KDE Plasma (elígelo al iniciar sesión)"
    fi
    if [ "$JUEGOS" = 1 ] || pregunta_no "¿Instalar el pack de juegos (Steam, Lutris, Heroic, MangoHud, GameMode)? Luego también: irokai juegos instalar"; then
        bash "$IROKAI/share/pack_juegos.sh" || aviso "El pack de juegos no se instaló entero: «irokai juegos instalar» lo reintenta"
    fi
else
    paso "1-2/9 Paquetes: omitido (--sin-paquetes)"
fi

# ── 3. Backup ─────────────────────────────────────────────────
paso "3/9 Copia de seguridad de tu configuración"
COPIA="$HOME/.local/share/irokai/copias/$(date +%Y%m%d-%H%M%S).tar.gz"
mkdir -p "$(dirname "$COPIA")"
mkdir -p "$CFG"
# everything the installer edits or replaces, and only what is there (tar complains about missing names)
QUE=(); for f in hypr niri sway labwc wayfire.ini fish kitty fastfetch starship.toml cava mpv noctalia irokai quickshell uwsm autostart gtk-3.0 gtk-4.0 qt5ct qt6ct btop kdeglobals mimeapps.list gamemode.ini \
    Code/User/settings.json spicetify spotify-launcher.conf code-flags.conf; do [ ! -e "$CFG/$f" ] || QUE+=("$f"); done
if [ ${#QUE[@]} -eq 0 ]; then ok "no había nada que guardar"
elif tar czf "$COPIA" -C "$CFG" --ignore-failed-read "${QUE[@]}" 2>/dev/null; [ $? -le 1 ] && [ -s "$COPIA" ]; then ok "guardada en {}" "$COPIA"   # 1: a file changed meanwhile; the copy is fine
else
    rm -f "$COPIA"; aviso "No se pudo guardar la copia (¿disco lleno?)."
    { [ "$SI" != 1 ] && pregunta_no "¿Seguir sin copia?"; } || { di "No se ha tocado tu configuración."; exit 1; }
fi

# Without Hyprland (Fedora does not package it) its config is not created: Irokai goes into the compositor that is there
SIN_HYPR=0; [ "$FAMILIA" = arch ] || existe Hyprland || SIN_HYPR=1

# ── 4. Hyprland and Noctalia base config (from CachyOS) if missing ──
paso "4/9 Configuración base"
for d in hypr noctalia kitty btop gtk-3.0 gtk-4.0 qt6ct uwsm; do
    if [ ! -e "$CFG/$d" ] && [ -e "$SKEL/.config/$d" ]; then
        if cp -r "$SKEL/.config/$d" "$CFG/$d"; then ok "base de {} copiada de tu sistema" "$d"; else aviso "no se pudo copiar la base de {}" "$d"; fi
    fi
done
# No Hyprland config at all (Arch, EndeavourOS…): use Irokai's own base, laid out like CachyOS's
if [ "$SIN_HYPR" = 0 ] && [ ! -f "$CFG/hypr/hyprland.lua" ]; then
    if [ -f "$CFG/hypr/hyprland.conf" ] && grep -qv '^\s*#' "$CFG/hypr/hyprland.conf" 2>/dev/null && [ "$SI" != 1 ]; then
        aviso "Tienes una configuración antigua (hyprland.conf). Irokai usa la nueva en Lua (Hyprland ≥ 0.55);"
        aviso "la tuya queda guardada en la copia de seguridad."
    fi
    mkdir -p "$CFG/hypr/config"
    cp -n "$IROKAI/share/base-hypr/hyprland.lua" "$CFG/hypr/hyprland.lua"
    cp -n "$IROKAI/share/base-hypr/config/"*.lua "$CFG/hypr/config/"
    ok "configuración base de Hyprland de Irokai (tu sistema no traía una)"
fi

# ── 5. Commands ───────────────────────────────────────────────
paso "5/9 Comandos (irokai, fondo, estilo, menu, animado, pantallas)"
mkdir -p "$BIN"
for c in irokai fondo estilo menu animado fondo-animado; do ln -sfn "$IROKAI/bin/irokai" "$BIN/$c"; done
ln -sfn "$IROKAI/bin/pantallas" "$BIN/pantallas"
chmod +x "$IROKAI/bin/"* "$IROKAI/install.sh" "$IROKAI/uninstall.sh"
ok "comandos en {}" "$BIN"

# ── 6. Hyprland ───────────────────────────────────────────────
if [ "$SIN_HYPR" = 0 ]; then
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
    # "irokai _noctalia" starts Irokai Shell on the same GPU as the compositor, so the NVIDIA card can stay asleep.
    # "|| noctalia": if Irokai fails to start (half-finished update, a bug), there is still a bar.
    t = t.replace('hl.exec_cmd("noctalia")', 'hl.exec_cmd("~/.local/bin/irokai _noctalia || noctalia")')
    t = t.replace('hl.exec_cmd("~/.local/bin/irokai _noctalia")', 'hl.exec_cmd("~/.local/bin/irokai _noctalia || noctalia")')
    return t
editar(os.path.join(hc, "autostart.lua"), arranque)

def atajos(t):
    t = re.sub(r'\nhl\.bind\(mainMod \.\. " \+ (ALT|CONTROL) \+ W",.*fondo-animado.*', '', t)
    t = re.sub(r'\nhl\.bind\(mainMod \.\. " \+ F8",.*pantallas.*', '', t)
    t = re.sub(r'\nhl\.bind\("XF86Display",.*pantallas.*', '', t)
    # Super+Shift+S takes a screenshot, as on Windows, so CachyOS's scratchpad binds on those keys go
    t = re.sub(r'\nhl\.bind\(mainMod \.\. " \+ SHIFT \+ S",\s*hl\.dsp\.window\.move\(\{ workspace = "special" \}\)\)', '', t)
    t = re.sub(r'\nhl\.bind\(mainMod \.\. " \+ S",\s*hl\.dsp\.workspace\.toggle_special\(\)\)', '', t)
    for d in ("up", "down"):
        t = t.replace(f'hl.dsp.exec_cmd(noctCall .. "volume-{d}")', f'hl.dsp.exec_cmd(noctCall .. "volume-{d} && ~/.local/bin/irokai _evento volumen")')
    return t
editar(os.path.join(hc, "binds.lua"), atajos)

# Only workspace 1 is the monitor's default. With 1, 2 and 3 all marked default, Hyprland
# hesitates when switching workspaces or when the monitor is reconnected.
editar(os.path.join(hc, "workspaces.lua"),
       lambda t: re.sub(r'(?m)^(hl\.workspace_rule\(\{ workspace = "[2-9]", monitor = MONITOR1), default = true,', r'\1,', t))

def monitores(t):
    t = t.replace('mode      = "preferred",\n    position  = "auto",', 'mode      = "highrr",\n    position  = "auto",', 1)
    if "config.pantallas" not in t:
        # monitor hotplug events are handled in irokai.lua (one handler, so they run in order)
        t += '\n-- Modo y posición de pantallas: los cambia el comando «pantallas» (Super+Alt+P)\npcall(require, "config.pantallas")\n'
    return t
editar(os.path.join(hc, "monitors.lua"), monitores)

def teclado(t):   # system keyboard layout, plus US English as a second layout (Alt+Shift)
    if "kb_layout" in t: return t
    capas = distrib if distrib.startswith("us") else f"{distrib},us"
    return t.replace("input = {", f'input = {{\n        kb_layout = "{capas}",\n        kb_options = "grp:alt_shift_toggle",\n        numlock_by_default = true,', 1)
editar(os.path.join(hc, "inputs.lua"), teclado)
PY
ok "integrado sin pisar tus atajos (copia en {})" "$COPIA"
else paso "6/9 Atajos y arranque en tu compositor"; fi
if [ "$FAMILIA" != arch ]; then
    for c in $(distro_compositores); do [ "$c" = hyprland ] || python3 "$IROKAI/share/compositores.py" preparar "$c" | sed "s/^/   /" || aviso "{}: prepáralo luego con «irokai compositor preparar {}»" "$c" "$c"; done
fi

# ── 7. Irokai Shell: bar, dock, notifications, panels, widgets, lock screen ──
paso "7/9 Irokai Shell: barra, dock, avisos, paneles, widgets y bloqueo"
# Quickshell loads "irokai" from ~/.config/quickshell/irokai, which links to the shell shipped here
mkdir -p "$CFG/quickshell"; ln -sfn "$IROKAI/shell" "$CFG/quickshell/irokai"
# Default shell settings, only if there are none yet. Written atomically because the shell watches the file.
mkdir -p "$CFG/irokai"
if [ ! -f "$CFG/irokai/shell.json" ]; then
    printf '{\n "dockFijados": ["firefox", "kitty", "org.kde.dolphin", "code", "spotify-launcher"],\n "barraPosicion": "arriba",\n "efectos": "auto"\n}\n' > "$CFG/irokai/shell.json.tmp"
    mv -f "$CFG/irokai/shell.json.tmp" "$CFG/irokai/shell.json"
fi
"$IROKAI/bin/irokai" _gamemode-ini 2>/dev/null || true          # turn on game mode when a game starts (if GameMode is installed)
# Matching app themes: community templates are downloaded on this machine, they are not bundled
( python3 "$IROKAI/share/plantillas_apps.py" descargar >/dev/null 2>&1 & )
# System monitor: real Intel GPU load (3D engine counters, the same source as Windows Task Manager)
if [ "$FAMILIA" = arch ] && lspci 2>/dev/null | grep -iE 'vga|3d' | grep -qi intel; then
    sudo pacman -S --needed --noconfirm intel-gpu-tools >/dev/null 2>&1 && sudo setcap cap_perfmon=ep /usr/bin/intel_gpu_top 2>/dev/null
    sudo install -Dm644 "$IROKAI/share/pacman/irokai-intel-gpu-top.hook" /etc/pacman.d/hooks/irokai-intel-gpu-top.hook 2>/dev/null || true
    # (the desktop only starts the meter while the system monitor is visible, so nothing runs all day)
fi
# Hyprland border colours follow the wallpaper instantly, without reloading Hyprland
mkdir -p "$CFG/systemd/user"; cp "$IROKAI/share/systemd/irokai-bordes.path" "$IROKAI/share/systemd/irokai-bordes.service" "$CFG/systemd/user/"
systemctl --user daemon-reload 2>/dev/null && systemctl --user enable --now irokai-bordes.path >/dev/null 2>&1 || true
# Matching app themes: repaint an app when it is installed or removed
cp "$IROKAI/share/systemd/irokai-apps.path" "$IROKAI/share/systemd/irokai-apps.service" "$CFG/systemd/user/"
systemctl --user daemon-reload 2>/dev/null && systemctl --user enable --now irokai-apps.path >/dev/null 2>&1 || true
"$IROKAI/bin/irokai" _instalar-extras >/dev/null 2>&1 || true
# Files and folders to match (KDE apps live, Papirus folders in the wallpaper colour)
if pacman -Q plasma-integration >/dev/null 2>&1 && [ -f "$CFG/uwsm/env" ]; then
    sed -i 's/^export QT_QPA_PLATFORMTHEME=.*/export QT_QPA_PLATFORMTHEME="kde"   # Irokai: apps KDE cambian de color en vivo/' "$CFG/uwsm/env"
fi
existe kwriteconfig6 && kwriteconfig6 --file kdeglobals --group Icons --key Theme Papirus-Dark
mkdir -p "$CFG/cava"; [ -f "$CFG/cava/config" ] || cp "$IROKAI/config/cava/config" "$CFG/cava/config"
# (its screenshots go with the others, in the system's own pictures folder: ~/Pictures on an English system)
mkdir -p "$CFG/mpv"; [ -f "$CFG/mpv/mpv.conf" ] || while IFS= read -r l; do
    case "$l" in screenshot-directory=*) l="screenshot-directory=$PICS/Capturas" ;; esac; printf '%s\n' "$l"
done < "$IROKAI/config/mpv/mpv.conf" > "$CFG/mpv/mpv.conf"
existe xdg-mime && xdg-mime default mpv.desktop video/mp4 video/x-matroska video/webm video/quicktime 2>/dev/null
# Inside a running Hyprland: stop Noctalia (it stays installed so "irokai volver" can go back to 2.x) and start Irokai Shell
if [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then
    pkill -x noctalia 2>/dev/null || true
    ( setsid "$IROKAI/bin/irokai" _escritorio >/dev/null 2>&1 & )
fi
ok "barra, dock, avisos, paneles, widgets y pantalla de bloqueo de Irokai"

# ── 8. Terminal, apps and launcher ────────────────────────────
paso "8/9 Terminal, VS Code, Spotify y lanzador de apps"
mkdir -p "$CFG/fish/conf.d" "$CFG/fastfetch" "$CFG/kitty" "$APPS" "$CFG/Code/User"
ln -sfn "$IROKAI/config/fish/irokai.fish" "$CFG/fish/conf.d/irokai.fish"
if [ "$SI" != 1 ] && existe fish && [ "$(basename "${SHELL:-}")" != fish ] && pregunta "¿Usar fish como terminal por defecto? (te pedirá la contraseña)"; then
    chsh -s "$(command -v fish)" || aviso "No se pudo cambiar; hazlo luego con: chsh -s {}" "$(command -v fish)"
fi
for par in "starship.toml:starship.toml" "kitty/kitty.conf:kitty/kitty.conf" "fastfetch/config.jsonc:fastfetch/config.jsonc"; do
    o="${par%%:*}"; dst="$CFG/${par#*:}"
    [ -f "$dst" ] && ! grep -q "palettes.irokai\|おかえり\|themes/noctalia.conf" "$dst" && cp "$dst" "$dst.antes-de-irokai"
    cp "$IROKAI/config/$o" "$dst"
done
[ -f "$CFG/kitty/themes/noctalia.conf" ] || { mkdir -p "$CFG/kitty/themes"; : > "$CFG/kitty/themes/noctalia.conf"; }
# VS Code: settings, icon extension and native Wayland
[ -f "$CFG/Code/User/settings.json" ] || cp "$IROKAI/config/vscode/settings.json" "$CFG/Code/User/settings.json"
# the user's own settings are saved once, and the uninstaller puts them back
copia_previa() { [ -f "$2" ] && ! cmp -s "$1" "$2" && [ ! -e "$2.antes-de-irokai" ] && cp "$2" "$2.antes-de-irokai"; cp "$1" "$2"; }
copia_previa "$IROKAI/config/vscode/code-flags.conf" "$CFG/code-flags.conf"
# free extensions (MIT): file icons and inline errors
if existe code; then
    for ext in PKief.material-icon-theme usernamehw.errorlens; do code --install-extension "$ext" --force >/dev/null 2>&1; done
    ok "VS Code configurado (iconos Material, Error Lens y colores de tu estética)"
fi
# Official Spotify (spotify-launcher) under Wayland. The matching theme is OPTIONAL and the user turns it on:
copia_previa "$IROKAI/config/spotify/spotify-launcher.conf" "$CFG/spotify-launcher.conf"
existe spotify-launcher && ok "Spotify oficial instalado. Tema a juego opcional: «irokai spotify-tema activar» (lee el aviso antes)"
# dark GTK and Papirus icons
existe gsettings && { gsettings set org.gnome.desktop.interface color-scheme prefer-dark; gsettings set org.gnome.desktop.interface icon-theme Papirus-Dark; }
existe papirus-folders && papirus-folders -C red --theme Papirus-Dark >/dev/null 2>&1
ok "fish, starship, fastfetch, kitty, lanzador (Super+Espacio → «Irokai»), iconos Papirus"

# ── 9. Wallpapers ─────────────────────────────────────────────
paso "9/9 Fondos"
mkdir -p "$WALLS" "$CFG/irokai"
di "Generando los fondos originales de Irokai (arte propio, ~1-3 min)…"
python3 "$IROKAI/share/originales/generar.py" "$WALLS" | tail -3
[ -d /usr/share/wallpapers/cachyos-wallpapers ] && mkdir -p "$WALLS/cachyos" && cp -n /usr/share/wallpapers/cachyos-wallpapers/*.{png,jpg} "$WALLS/cachyos/" 2>/dev/null
"$BIN/irokai" estado >/dev/null 2>&1   # creates ~/.config/irokai/irokai.conf
sed -i "s|^WALLPAPERS=.*|WALLPAPERS=\"$WALLS\"   # carpeta de fondos (una subcarpeta por categoría)|" "$CFG/irokai/irokai.conf"
N_FONDOS="$(find -H "$WALLS" -xtype f | wc -l)"
[ "$N_FONDOS" -gt 0 ] && ok "{} fondos en {}" "$N_FONDOS" "$WALLS" || aviso "No se pudieron generar los fondos: repítelo con «python3 {}/share/originales/generar.py \"{}\"» o pon los tuyos en {}" "$IROKAI" "$WALLS" "$WALLS"
echo; di "Packs de la comunidad (opcional): colecciones públicas de GitHub con más fondos."
di "Son contenido de terceros: Irokai solo te ayuda a descargarlos tú, para tu uso personal."
if pregunta_no "¿Descargarlos ahora? (también puedes hacerlo luego con «irokai fondos descargar»)"; then
    "$BIN/irokai" fondos descargar
fi

# ── Input method ──────────────────────────────────────────────
# fcitx5 without Japanese enabled only adds a duplicate layout to the bar, so it is not started (irokai-japones turns it on)
if [ -f /etc/xdg/autostart/org.fcitx.Fcitx5.desktop ] && ! grep -q mozc "$CFG/fcitx5/profile" 2>/dev/null; then
    mkdir -p "$CFG/autostart"
    printf '[Desktop Entry]\nType=Application\nName=Fcitx 5\nHidden=true\n' > "$CFG/autostart/org.fcitx.Fcitx5.desktop"
fi

# ── GPUs: the desktop only opens the integrated one (so the NVIDIA card can sleep) ──
"$BIN/irokai" _env-graficas
# Intel+NVIDIA laptops: the driver may ship with runtime power management off ("Runtime D3 status: Disabled"),
# which keeps the NVIDIA card powered all the time even when idle. Turn it on (NVIDIA's own advice); takes effect after a reboot.
if grep -qs 'Runtime D3 status: *Disabled' /proc/driver/nvidia/gpus/*/power && lspci 2>/dev/null | grep -iE 'vga|3d' | grep -qi intel \
    && compgen -G '/sys/class/power_supply/BAT*' >/dev/null \
    && { paso "Ahorro de batería de la NVIDIA"; di "Tu NVIDIA se queda encendida aunque no la uses. Para que se apague sola hay que tocar el arranque del sistema (pide tu contraseña; se nota al reiniciar)."; pregunta "¿Activarlo?"; }; then
    printf '# Irokai: la NVIDIA se apaga sola cuando no se usa (portátiles con Intel+NVIDIA)\noptions nvidia NVreg_DynamicPowerManagement=0x02\n' \
        | sudo tee /etc/modprobe.d/irokai-nvidia-energia.conf >/dev/null && {
        # with Limine (CachyOS) the initramfs has to be rebuilt with its own tool: "mkinitcpio -P" doesn't copy it where Limine reads it
        if command -v limine-mkinitcpio >/dev/null; then sudo limine-mkinitcpio >/dev/null 2>&1
        elif command -v mkinitcpio >/dev/null; then sudo mkinitcpio -P >/dev/null 2>&1
        elif command -v dracut >/dev/null; then sudo dracut --regenerate-all -f >/dev/null 2>&1; fi; } \
        && ok "La NVIDIA se apagará sola tras reiniciar" \
        || aviso "No se pudo preparar el arranque para la NVIDIA: seguirá encendida. Irokai funciona igual; cuéntalo en soporte si te gasta mucha batería."
fi

# ── First look ────────────────────────────────────────────────
"$BIN/irokai" _arranque >/dev/null 2>&1
if [ ! -f "$HOME/.local/state/irokai/estilo" ]; then
    "$BIN/irokai" estilo samurai >/dev/null 2>&1
    # welcome wallpaper: the brand one (red, 色界), to go with the Samurái look
    [ -f "$WALLS/irokai/irokai-irokai-1.png" ] && "$BIN/irokai" fondo "$WALLS/irokai/irokai-irokai-1.png" >/dev/null 2>&1
    # with no desktop running nobody fires the wallpaper hook: write the look down now
    [ -f "$HOME/.local/state/irokai/estilo" ] || "$BIN/irokai" estilo aplicar samurai >/dev/null 2>&1
fi

# ── How Irokai starts ──
# Without a login manager (minimal Arch) nothing would start Hyprland, so offer to start it on TTY 1 login.
ENTRAR="$(t "Cierra sesión y vuelve a entrar para que todo arranque solo.")"
if [ "$SIN_HYPR" = 1 ]; then
    ENTRAR="$(t "Cierra sesión y, en la pantalla de inicio, elige la sesión {}." "$(distro_compositores | paste -sd/)")"
    bash "$IROKAI/share/entrar_tty.sh" hay-pantalla || { c="$(distro_compositores | head -1)"; [ "$c" != niri ] || c="niri --session"
        ENTRAR="$(t "Reinicia, entra con tu usuario en la pantalla de texto y escribe: {}" "dbus-run-session $c")"; }
elif ! bash "$IROKAI/share/entrar_tty.sh" hay-pantalla; then
    paso "Entrar en Irokai"
    di "No tienes pantalla de inicio de sesión: entras escribiendo tu usuario en la pantalla de texto."
    if pregunta "¿Arrancar Irokai solo al entrar en la primera pantalla de texto (Ctrl+Alt+F1)?"; then
        bash "$IROKAI/share/entrar_tty.sh" activar "$HOME" && ok "Al entrar en la TTY 1, Irokai arranca solo (si falla, vuelves a la terminal)"
        ENTRAR="$(t "Reinicia y entra con tu usuario en la primera pantalla de texto: Irokai arranca solo.")"
    else
        ENTRAR="$(t "Para arrancarlo, entra en una pantalla de texto y escribe: uwsm start hyprland.desktop")"
    fi
elif [ "${XDG_CURRENT_DESKTOP:-}" != Hyprland ]; then
    ENTRAR="$(t "Cierra sesión y, en la pantalla de inicio, elige la sesión «Hyprland» (la de uwsm si sale) para entrar en Irokai.")"
fi

if [ "$IDIOMA" = en ]; then cat <<EOF

${g}  ✔ Irokai is installed.${n}  $ENTRAR

   ${b}Super + M${n}   menu with everything    ${b}Super + Y${n}   pick an aesthetic
   ${b}Super + N${n}   next wallpaper          ${b}Super + H${n}   see every shortcut
   ${b}Super + Alt + G${n} guide               ${b}Super + I${n}   settings
   ${b}Super + Shift + S${n} screenshot        ${b}Super + Shift + E${n} move widgets

   ${b}Add your wallpapers:${n} «fondo añadir <image>», or copy them to $WALLS/mios
   ${b}More wallpapers:${n} «irokai fondos packs» (collections) · «irokai fondos buscar <topic>»
   ${b}Matching apps (optional):${n} «irokai apps» → VS Code, Spotify and Discord

   Uninstall: $IROKAI/uninstall.sh
EOF
else cat <<EOF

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
fi
