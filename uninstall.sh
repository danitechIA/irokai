#!/usr/bin/env bash
# 色界 Irokai uninstaller. Removes Irokai and puts your desktop back as it was (your wallpapers are kept).
set -uo pipefail
CFG="${XDG_CONFIG_HOME:-$HOME/.config}"; BIN="$HOME/.local/bin"; APPS="$HOME/.local/share/applications"
source "$(dirname "$(readlink -f "$0")")/share/idioma.sh"
x=""; [[ " $* " == *" --si "* || " $* " == *" -y "* ]] && x=s       # --si: don't ask (same as the installer)
[ -n "$x" ] || read -rp "$(t "¿Desinstalar Irokai?") [$([ "$IDIOMA" = en ] && echo y || echo s)/N] " x; [[ "$x" =~ ^[sSyY] ]] || exit 0

pkill -x mpvpaper 2>/dev/null
for c in irokai fondo estilo menu animado fondo-animado pantallas; do [ -L "$BIN/$c" ] && rm -f "$BIN/$c"; done
# the music orb from Irokai 2, only if Irokai built it (the old builder left this marker)
[ -f "$HOME/.local/share/irokai/esfera-instalada" ] && rm -f "$BIN/aurora-ncs" "$HOME/.local/share/irokai/esfera-instalada"
rm -f "$APPS"/irokai-*.desktop "$APPS/spotify-launcher.desktop" "$CFG/fish/conf.d/irokai.fish"
grep -l '^# Irokai: versión que se queda' "$APPS"/*.desktop 2>/dev/null | xargs -r rm -f   # launchers pinned to the integrated GPU
update-desktop-database "$APPS" >/dev/null 2>&1
# autologin into Hyprland on TTY 1 (machines without a login manager), if the installer set it up
bash "$(dirname "$(readlink -f "$0")")/share/entrar_tty.sh" quitar "$HOME" 2>/dev/null || true
rm -rf "$CFG/hypr/config/irokai" "$CFG/hypr/config/irokai.lua" "$CFG/hypr/config/irokai-atajos.lua"

python3 - "$CFG" <<'PY'
import sys, re, os
cfg = sys.argv[1]
def editar(p, f):
    if os.path.exists(p):
        s = open(p, encoding="utf-8").read()
        with open(p + ".tmp", "w", encoding="utf-8") as t: t.write(f(s))
        os.replace(p + ".tmp", p)   # atomic: Noctalia watches its config.toml
editar(f"{cfg}/hypr/hyprland.lua", lambda s: re.sub(r'\n-- 色界 Irokai.*?require\("config\.irokai"\)\n', '\n', s, flags=re.S).replace("IROKAI_ACENTO or c.secondary", "c.secondary"))
# autostart: Noctalia starts directly again (without the irokai command the bar wouldn't start)
editar(f"{cfg}/hypr/config/autostart.lua", lambda s: re.sub(r'\n\s*hl\.exec_cmd\("sleep [12] && ~/\.local/bin/(irokai _arranque|pantallas restaurar)"\)', '', s)
       .replace('hl.exec_cmd("~/.local/bin/irokai _noctalia || noctalia")', 'hl.exec_cmd("noctalia")')
       .replace('hl.exec_cmd("~/.local/bin/irokai _noctalia")', 'hl.exec_cmd("noctalia")'))
editar(f"{cfg}/hypr/config/binds.lua", lambda s: s.replace(' && ~/.local/bin/irokai _evento volumen', ''))
# Irokai's blocks in uwsm/env (desktop GPU): without them Hyprland picks the GPU by itself again
editar(f"{cfg}/uwsm/env", lambda s: re.sub(r'\n?# >>> irokai: [^\n]*>>>\n.*?# <<< irokai: [^\n]*<<<\n?', '\n', s, flags=re.S))
def noctalia_sin_irokai(s):
    # Irokai's hooks: only ITS lines inside [hooks] (they come before the user's); the header is removed
    # only if the section ends up empty, so the user's own hooks aren't left orphaned
    def sin_ganchos(m):
        cuerpo = "".join(l for l in m.group(2).splitlines(True) if "irokai" not in l)
        return (m.group(1) + cuerpo) if cuerpo.strip() else ""
    s = re.sub(r'(?ms)^(\[hooks\][ \t]*\n)(.*?)(?=^[ \t]*\[|\Z)', sin_ganchos, s)
    s = re.sub(r'(?m)^\[theme\.templates\.user\.irokai_[^\]]*\]\n(?:(?!\[)[^\n]*\n?)*', '', s)   # Irokai's templates
    walls = os.path.expanduser("~/Imágenes/Wallpapers")
    try: walls = re.search(r'WALLPAPERS="([^"]+)"', open(f"{cfg}/irokai/irokai.conf").read()).group(1).replace("$HOME", os.path.expanduser("~"))
    except Exception: pass
    # idle: without the irokai command the screen wouldn't turn off or lock, so hand it over to Noctalia's actions
    s = re.sub(r'action = "command"\ncommand = "[^"\n]*irokai _apagar-pantalla"\n', 'action = "screen_off"\n', s)
    s = re.sub(r'(?m)^#[^\n]*BLOQUEO_VACIO[^\n]*\n', '', s)
    s = re.sub(r'action = "command"\ncommand = "[^"\n]*irokai _bloquear"\n', 'action = "lock"\n', s)
    return s.replace('directory = "~/.cache/irokai/pantalla"', f'directory = "{walls}"')            # wallpapers: the real folder
editar(f"{cfg}/noctalia/config.toml", noctalia_sin_irokai)
PY
# GTK, Qt, KDE, btop and cava: out with Irokai's colours, the rest of each file stays
python3 "$(dirname "$(readlink -f "$0")")/share/colores_sistema.py" quitar 2>/dev/null
# whatever the installer moved aside goes back; whatever it wrote goes only if it's still Irokai's
find "$CFG" -maxdepth 3 -name '*.antes-de-irokai' 2>/dev/null | while read -r f; do mv -f "$f" "${f%.antes-de-irokai}"; done
head -1 "$CFG/gamemode.ini" 2>/dev/null | grep -q '^; Irokai:' && rm -f "$CFG/gamemode.ini"
grep -qx 'Hidden=true' "$CFG/autostart/org.fcitx.Fcitx5.desktop" 2>/dev/null && [ "$(wc -l < "$CFG/autostart/org.fcitx.Fcitx5.desktop")" -le 4 ] && rm -f "$CFG/autostart/org.fcitx.Fcitx5.desktop"
# the other compositors: only Irokai's lines come out of their files
for c in niri sway labwc wayfire; do python3 "$(dirname "$(readlink -f "$0")")/share/compositores.py" lista 2>/dev/null | grep -q "^$c|.*|preparado$" \
    && python3 "$(dirname "$(readlink -f "$0")")/share/compositores.py" quitar "$c" >/dev/null; done
# paru: only the line Irokai added (right below its comment)
[ -f "$HOME/.config/paru/paru.conf" ] && sed -i '/^# Irokai: sin parar en la revisión del PKGBUILD$/{N;/\nSkipReview$/d}' "$HOME/.config/paru/paru.conf"
for u in irokai-plugin.timer irokai-plugin.service irokai-horario.timer irokai-horario.service irokai-apps.path irokai-apps.service irokai-vesktop.path irokai-bordes.path irokai-gpu.service irokai-bordes.service irokai-vesktop.service; do
    systemctl --user disable --now "$u" >/dev/null 2>&1; rm -f "$CFG/systemd/user/$u"
done
systemctl --user daemon-reload >/dev/null 2>&1
[ -f /etc/pacman.d/hooks/irokai-intel-gpu-top.hook ] && sudo rm -f /etc/pacman.d/hooks/irokai-intel-gpu-top.hook
[ -f /etc/modprobe.d/irokai-nvidia-energia.conf ] && sudo rm -f /etc/modprobe.d/irokai-nvidia-energia.conf
[ -f /etc/udev/rules.d/90-irokai-bateria.rules ] && sudo rm -f /etc/udev/rules.d/90-irokai-bateria.rules
noctalia msg plugins disable irokai/escritorio >/dev/null 2>&1
noctalia msg plugins source remove irokai >/dev/null 2>&1
# remove Irokai Shell and bring back the stock bar (Noctalia), without leaving you without a desktop
pkill -f "^qs -c irokai" 2>/dev/null
rm -f "$CFG/quickshell/irokai"; rmdir "$CFG/quickshell" 2>/dev/null
rm -f "$HOME/.cache/irokai/filtro.frag"; hyprctl keyword decoration:screen_shader "[[EMPTY]]" >/dev/null 2>&1   # no night light or filters left on
if [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ] && command -v noctalia >/dev/null && ! pgrep -x noctalia >/dev/null; then
    ( setsid noctalia >/dev/null 2>&1 < /dev/null & )
fi
hyprctl reload >/dev/null 2>&1; noctalia msg config-reload >/dev/null 2>&1
t "✔ Irokai desinstalado. Tus copias de seguridad siguen en ~/.local/share/irokai/copias"; echo
t "  (para volver exactamente a como estabas: tar xzf <copia> -C ~/.config)"; echo
# the program and saved older versions (backups of your config, in "copias", are kept).
# Last thing in the script: if it runs from "programa", bash already has it open and finishes fine.
rm -rf "$HOME/.local/share/irokai/programa" "$HOME/.local/share/irokai/versiones"
