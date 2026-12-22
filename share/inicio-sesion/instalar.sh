#!/bin/bash
# 色界 Irokai · poner o quitar la pantalla de inicio de sesión de Irokai (necesita sudo: lo lanza «irokai inicio-sesion»).
# Uso: sudo instalar.sh activar <usuario> <carpeta de Irokai> | desactivar
# Nunca deja el equipo sin poder entrar: guarda la configuración de greetd y la orden de antes, y sesion.sh vuelve a ella si falla.
set -euo pipefail
C=/etc/greetd/config.toml
case "${1:-}" in
  activar)
    usuario="$2"; irokai="$3"
    command -v greetd >/dev/null || { echo "Falta greetd (sudo pacman -S greetd)"; exit 1; }
    [ -f "$C" ] || { echo "No hay $C"; exit 1; }
    mkdir -p /etc/irokai-greeter /usr/share/irokai-greeter /var/lib/irokai-greeter
    # la orden de antes (la primera vez): para volver y para la red de seguridad
    if [ ! -f /etc/irokai-greeter/config.toml.antes ]; then
        cp -a "$C" /etc/irokai-greeter/config.toml.antes
        grep -m1 '^command' "$C" | sed 's/^command *= *"\(.*\)"/\1/' > /etc/irokai-greeter/anterior
    fi
    rsync -a --delete "$irokai/shell/" /usr/share/irokai-greeter/shell/
    install -Dm644 "$irokai/share/idiomas/en.json" /usr/share/irokai-greeter/share/idiomas/en.json   # (Idioma.qml looks for it next to shell/)
    install -m644 "$irokai/share/inicio-sesion/hyprland.lua" /usr/share/irokai-greeter/hyprland.lua
    install -m755 "$irokai/share/inicio-sesion/sesion.sh" /usr/local/bin/irokai-greeter-session
    # el usuario deja aquí su fondo y sus colores (los lee el usuario «greeter»)
    chown "$usuario": /var/lib/irokai-greeter; chmod 755 /var/lib/irokai-greeter
    python3 - "$C" <<'PY'
import re, sys, os
p = sys.argv[1]; t = open(p).read()
t = re.sub(r'(?m)^command\s*=.*$', 'command = "/usr/local/bin/irokai-greeter-session"', t, count=1)
tmp = p + ".irokai"; open(tmp, "w").write(t); os.replace(tmp, p)
PY
    echo "✔ Pantalla de inicio de Irokai puesta. Se verá al cerrar sesión o reiniciar."
    ;;
  desactivar)
    [ -f /etc/irokai-greeter/config.toml.antes ] || { echo "No hay copia: nada que quitar"; exit 0; }
    cp -a /etc/irokai-greeter/config.toml.antes "$C"
    rm -f /usr/local/bin/irokai-greeter-session; rm -rf /usr/share/irokai-greeter /etc/irokai-greeter
    echo "✔ Vuelve la pantalla de inicio que tenías."
    ;;
  *) echo "Uso: $0 activar <usuario> <carpeta de Irokai> | desactivar"; exit 1 ;;
esac
