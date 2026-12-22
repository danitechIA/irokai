#!/usr/bin/env bash
# Irokai en Fedora, Debian, openSUSE y Void: instalador de verdad (paquetes incluidos) con un usuario nuevo y el escritorio en sway sin pantalla.
# Solo para un contenedor desechable, como root: crea un usuario con sudo sin contraseña. Lo lanza dev/publico/ci.yml.
#   dev/ci/otra-distro.sh [usuario] [--ya-instalado]
set -uo pipefail
[ "$(id -u)" = 0 ] && { [ -e /.dockerenv ] || [ -e /run/.containerenv ] || [ -n "${CI:-}${CONTENEDOR:-}" ]; } || { echo "Solo dentro de un contenedor desechable"; exit 1; }
REPO="$(cd "$(dirname "$0")/../.." && pwd)"; U="${1:-prueba}"; H="/home/$U"; fallos=0
ok()  { echo "  ✔ $*"; }
mal() { echo "  ✘ $*"; fallos=$((fallos + 1)); }
como() { runuser -u "$U" -- env -i HOME="$H" USER="$U" PATH="$H/.local/bin:/usr/bin:/bin" LANG=C.UTF-8 TERM=dumb IROKAI_PRUEBAS=1 "$@"; }

if [ "${2:-}" != --ya-instalado ]; then
    useradd -m "$U"; echo "$U ALL=(ALL) NOPASSWD:ALL" > "/etc/sudoers.d/$U"; chmod 440 "/etc/sudoers.d/$U"
    mkdir "$H/irokai"; tar -C "$REPO" --exclude=.git -cf - . | tar -C "$H/irokai" -xf -; chown -R "$U": "$H"
    if (cd "$H" && como bash irokai/install.sh --si) </dev/null > /tmp/instalar.log 2>&1; then ok "install.sh termina bien"; else mal "install.sh falla"; tail -40 /tmp/instalar.log; fi
    grep -E "Traceback|command not found|syntax error|unbound variable" /tmp/instalar.log && mal "errores en la salida del instalador"
fi
[ -s "$H/.local/state/irokai/estilo" ] && ok "estética de serie apuntada" || mal "recién instalado no hay estética"

# cap_sys_nice does not exist in a container and the kernel refuses to run a program that has it: a copy of sway loses it
b="$(command -v sway)" && cp "$b" "$b.sin" && mv "$b.sin" "$b"
cat > "$H/dentro.sh" <<'D'
#!/bin/bash
for _ in $(seq 100); do qs -c irokai ipc call panel estado >/dev/null 2>&1 && break; sleep 0.3; done
sleep 3; grim ~/escritorio.png; qs -c irokai ipc call panel abrir centro inicio; sleep 2
qs -c irokai ipc call panel estado 2>/dev/null | tail -1 > ~/panel.txt; grim ~/centro.png; qs -c irokai ipc call panel cerrar
notify-send -a Prueba Hola; sleep 1; qs -c irokai ipc call notificaciones cuantas 2>/dev/null | tail -1 > ~/avisos.txt
irokai diagnostico --breve > ~/diagnostico.txt 2>&1; pgrep -x waybar > ~/waybar.txt; touch ~/fin; swaymsg exit
D
chmod +x "$H/dentro.sh"; rm -f "$H/fin"
como bash -c 'mkdir -p ~/.config/sway; cp -n /etc/sway/config ~/.config/sway/config; irokai compositor preparar sway; grep -v "^output .* bg " ~/.config/sway/config > ~/.config/sway/prueba.conf; echo "exec ~/dentro.sh" >> ~/.config/sway/prueba.conf; mkdir -p -m 700 /tmp/run-'"$U"
como XDG_RUNTIME_DIR="/tmp/run-$U" XDG_CURRENT_DESKTOP=sway WLR_BACKENDS=headless WLR_LIBINPUT_NO_DEVICES=1 LIBSEAT_BACKEND=noop WLR_RENDERER=pixman LIBGL_ALWAYS_SOFTWARE=1 \
    timeout 75 dbus-run-session -- sway -c "$H/.config/sway/prueba.conf" > /tmp/sway.log 2>&1
[ -f "$H/fin" ] && ok "el escritorio arranca en sway" || { mal "el escritorio no arranca"; tail -30 /tmp/sway.log; }
[ "$(cat "$H/panel.txt" 2>/dev/null)" = centro ] && ok "el Centro se abre" || mal "el Centro no se abre"
[ -s "$H/waybar.txt" ] && mal "waybar sigue en marcha: dos barras" || ok "una sola barra"
[ "$(cat "$H/avisos.txt" 2>/dev/null)" = 1 ] && ok "los avisos llegan a Irokai" || mal "los avisos no llegan a Irokai (¿otro programa los recibe?)"
echo "── diagnóstico"; cat "$H/diagnostico.txt" 2>/dev/null
grep -q "Algo ha cambiado\|Faltan programas" "$H/diagnostico.txt" && mal "el diagnóstico se queja de algo que aquí es normal"
[ "$fallos" -eq 0 ] && echo "TODO BIEN" || { echo "$fallos fallo(s)"; exit 1; }
