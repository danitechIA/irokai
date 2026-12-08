#!/usr/bin/env bash
# 色界 Irokai — desinstalador. Quita Irokai y deja tu escritorio como estaba (sin borrar tus fondos).
set -uo pipefail
CFG="${XDG_CONFIG_HOME:-$HOME/.config}"; BIN="$HOME/.local/bin"; APPS="$HOME/.local/share/applications"
x=""; [[ " $* " == *" --si "* || " $* " == *" -y "* ]] && x=s       # --si: sin preguntar (como el instalador)
[ -n "$x" ] || read -rp "¿Desinstalar Irokai? [s/N] " x; [[ "$x" =~ ^[sSyY] ]] || exit 0

pkill -x mpvpaper 2>/dev/null
for c in irokai fondo estilo menu animado fondo-animado pantallas; do [ -L "$BIN/$c" ] && rm -f "$BIN/$c"; done
# la esfera de música, solo si la compiló Irokai (share/esfera_instalar.sh deja la marca)
[ -f "$HOME/.local/share/irokai/esfera-instalada" ] && rm -f "$BIN/aurora-ncs" "$HOME/.local/share/irokai/esfera-instalada"
rm -f "$APPS"/irokai-*.desktop "$APPS/spotify-launcher.desktop" "$CFG/fish/conf.d/irokai.fish"
grep -l '^# Irokai: versión que se queda' "$APPS"/*.desktop 2>/dev/null | xargs -r rm -f   # lanzadores en la gráfica integrada
update-desktop-database "$APPS" >/dev/null 2>&1
# arranque en la TTY 1 (equipos sin pantalla de inicio de sesión), si lo puso el instalador
bash "$(dirname "$(readlink -f "$0")")/share/entrar_tty.sh" quitar "$HOME" 2>/dev/null || true
rm -rf "$CFG/hypr/config/irokai" "$CFG/hypr/config/irokai.lua" "$CFG/hypr/config/irokai-atajos.lua"

python3 - "$CFG" <<'PY'
import sys, re, os
cfg = sys.argv[1]
def editar(p, f):
    if os.path.exists(p):
        s = open(p, encoding="utf-8").read()
        with open(p + ".tmp", "w", encoding="utf-8") as t: t.write(f(s))
        os.replace(p + ".tmp", p)   # atómico: Noctalia vigila su config.toml
editar(f"{cfg}/hypr/hyprland.lua", lambda s: re.sub(r'\n-- 色界 Irokai.*?require\("config\.irokai"\)\n', '\n', s, flags=re.S).replace("IROKAI_ACENTO or c.secondary", "c.secondary"))
# autostart: Noctalia vuelve a arrancar directamente (si no, sin el comando irokai no arrancaría la barra)
editar(f"{cfg}/hypr/config/autostart.lua", lambda s: re.sub(r'\n\s*hl\.exec_cmd\("sleep [12] && ~/\.local/bin/(irokai _arranque|pantallas restaurar)"\)', '', s)
       .replace('hl.exec_cmd("~/.local/bin/irokai _noctalia || noctalia")', 'hl.exec_cmd("noctalia")')
       .replace('hl.exec_cmd("~/.local/bin/irokai _noctalia")', 'hl.exec_cmd("noctalia")'))
editar(f"{cfg}/hypr/config/binds.lua", lambda s: s.replace(' && ~/.local/bin/irokai _evento volumen', ''))
# bloques de Irokai en uwsm/env (gráfica del escritorio): sin ellos Hyprland vuelve a elegir la gráfica él solo
editar(f"{cfg}/uwsm/env", lambda s: re.sub(r'\n?# >>> irokai: [^\n]*>>>\n.*?# <<< irokai: [^\n]*<<<\n?', '\n', s, flags=re.S))
def noctalia_sin_irokai(s):
    # ganchos de Irokai: solo SUS líneas dentro de [hooks] (van delante de las del usuario); la cabecera se quita
    # únicamente si la sección queda vacía. Antes se borraba la cabecera y los ganchos del usuario quedaban huérfanos
    def sin_ganchos(m):
        cuerpo = "".join(l for l in m.group(2).splitlines(True) if "irokai" not in l)
        return (m.group(1) + cuerpo) if cuerpo.strip() else ""
    s = re.sub(r'(?ms)^(\[hooks\][ \t]*\n)(.*?)(?=^[ \t]*\[|\Z)', sin_ganchos, s)
    s = re.sub(r'(?m)^\[theme\.templates\.user\.irokai_[^\]]*\]\n(?:(?!\[)[^\n]*\n?)*', '', s)   # plantillas de Irokai
    walls = os.path.expanduser("~/Imágenes/Wallpapers")
    try: walls = re.search(r'WALLPAPERS="([^"]+)"', open(f"{cfg}/irokai/irokai.conf").read()).group(1).replace("$HOME", os.path.expanduser("~"))
    except Exception: pass
    # inactividad: sin el comando irokai la pantalla no se apagaría ni la sesión se bloquearía; pasan a las acciones de Noctalia
    s = re.sub(r'action = "command"\ncommand = "[^"\n]*irokai _apagar-pantalla"\n', 'action = "screen_off"\n', s)
    s = re.sub(r'(?m)^#[^\n]*BLOQUEO_VACIO[^\n]*\n', '', s)
    s = re.sub(r'action = "command"\ncommand = "[^"\n]*irokai _bloquear"\n', 'action = "lock"\n', s)
    return s.replace('directory = "~/.cache/irokai/pantalla"', f'directory = "{walls}"')            # fondos: la carpeta real
editar(f"{cfg}/noctalia/config.toml", noctalia_sin_irokai)
PY
# lo que el instalador apartó vuelve a su sitio; lo que escribió él, solo si sigue siendo suyo
find "$CFG" -maxdepth 3 -name '*.antes-de-irokai' 2>/dev/null | while read -r f; do mv -f "$f" "${f%.antes-de-irokai}"; done
head -1 "$CFG/gamemode.ini" 2>/dev/null | grep -q '^; Irokai:' && rm -f "$CFG/gamemode.ini"
grep -qx 'Hidden=true' "$CFG/autostart/org.fcitx.Fcitx5.desktop" 2>/dev/null && [ "$(wc -l < "$CFG/autostart/org.fcitx.Fcitx5.desktop")" -le 4 ] && rm -f "$CFG/autostart/org.fcitx.Fcitx5.desktop"
# paru: solo la línea que añadió Irokai (va justo debajo de su comentario)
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
# Irokai 3: fuera el escritorio de Irokai (Irokai Shell) y vuelve la barra de siempre (Noctalia), sin dejarte sin escritorio
pkill -f "^qs -c irokai" 2>/dev/null
rm -f "$CFG/quickshell/irokai"; rmdir "$CFG/quickshell" 2>/dev/null
rm -f "$HOME/.cache/irokai/filtro.frag"; hyprctl keyword decoration:screen_shader "[[EMPTY]]" >/dev/null 2>&1   # sin luz nocturna ni filtros puestos
if [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ] && command -v noctalia >/dev/null && ! pgrep -x noctalia >/dev/null; then
    ( setsid noctalia >/dev/null 2>&1 < /dev/null & )
fi
hyprctl reload >/dev/null 2>&1; noctalia msg config-reload >/dev/null 2>&1
echo "✔ Irokai desinstalado. Tus copias de seguridad siguen en ~/.local/share/irokai/copias"
echo "  (para volver exactamente a como estabas: tar xzf <copia> -C ~/.config)"
# el programa y las versiones anteriores guardadas (las copias de tu configuración, en «copias», se conservan).
# Lo último del script: si se ejecuta desde «programa», bash ya lo tiene abierto y termina igual.
rm -rf "$HOME/.local/share/irokai/programa" "$HOME/.local/share/irokai/versiones"
