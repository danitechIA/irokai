#!/usr/bin/env bash
# Prueba de instalación y desinstalación en un HOME vacío (CI y local). No toca la sesión real:
# hyprctl, noctalia, systemctl, sudo y demás se simulan; Hyprland valida de verdad la configuración resultante.
# Uso: dev/ci/instalacion.sh            (como usuario normal; en CI lo lanza el workflow)
# INST_LANG=en_US.UTF-8: los textos en inglés. En un PC con el escritorio puesto, solo dentro de bwrap --unshare-pid:
# uninstall.sh cierra Irokai por su nombre.
set -uo pipefail
REPO="$(cd "$(dirname "$0")/../.." && pwd)"
T="$(mktemp -d)"; H="$T/home"; ST="$T/stub"; mkdir -p "$H" "$ST"
fallos=0
ok()  { echo "  ✔ $*"; }
mal() { echo "  ✘ $*"; fallos=$((fallos + 1)); }

for c in sudo hyprctl noctalia qs systemctl notify-send localectl setcap kitten pw-play gsettings \
         update-desktop-database spicetify code dbus-update-activation-environment flatpak powerprofilesctl wl-copy xdg-open paru makepkg; do
    printf '#!/bin/sh\necho "%s $*" >> "%s/llamadas.log"\nexit 0\n' "$c" "$T" > "$ST/$c"; chmod +x "$ST/$c"
done
printf '#!/bin/sh\nexit 1\n' > "$ST/curl"; chmod +x "$ST/curl"      # sin red: nada se descarga
E=(env -i IROKAI_PRUEBAS=1 ${IROKAI_SKEL:+IROKAI_SKEL="$IROKAI_SKEL"} HOME="$H" PATH="$ST:/usr/bin:/bin" LANG="${INST_LANG:-C.UTF-8}" TERM=dumb XDG_RUNTIME_DIR="$T/run" XDG_CONFIG_HOME="$H/.config" XDG_DATA_HOME="$H/.local/share" XDG_STATE_HOME="$H/.local/state" XDG_CACHE_HOME="$H/.cache")
mkdir -p "$T/run"; chmod 700 "$T/run"

echo "── Instalar en un HOME vacío"
if (cd "$T" && "${E[@]}" bash "$REPO/install.sh" --sin-paquetes --si) </dev/null > "$T/instalar.log" 2>&1; then ok "install.sh termina bien"
else mal "install.sh falla (código $?)"; tail -20 "$T/instalar.log"; fi
grep -E "Traceback|command not found|syntax error|unbound variable" "$T/instalar.log" && mal "errores en la salida del instalador"
grep -q "configuración base de Hyprland de Irokai" "$T/instalar.log" && echo "  · sin configuración de Hyprland en el sistema: se usó la base de Irokai"

C="$H/.config"
for f in hypr/hyprland.lua hypr/config/irokai.lua hypr/config/irokai-atajos.lua irokai/irokai.conf irokai/shell.json; do
    [ -e "$C/$f" ] && ok "existe $f" || mal "falta $f"
done
[ -L "$H/.local/bin/irokai" ] && ok "comando irokai" || mal "falta el comando irokai"
# Irokai 3: Quickshell carga «irokai» desde ~/.config/quickshell/irokai → la carpeta shell/ instalada
[ -f "$C/quickshell/irokai/shell.qml" ] && ok "Irokai Shell enlazado en ~/.config/quickshell/irokai" || mal "falta ~/.config/quickshell/irokai"
python3 -c "import json,sys; d=json.load(open(sys.argv[1])); assert d['dockFijados']" "$C/irokai/shell.json" 2>/dev/null && ok "ajustes del escritorio de serie (dock)" || mal "shell.json sin dock"
grep -q 'irokai _noctalia || noctalia' "$C/hypr/config/autostart.lua" && ok "Noctalia arranca aunque Irokai falle" || mal "autostart sin plan B para Noctalia"
grep -q 'require("config.irokai")' "$C/hypr/hyprland.lua" && ok "Irokai integrado en hyprland.lua" || mal "hyprland.lua sin Irokai"

if command -v Hyprland >/dev/null; then
    # entorno limpio: dentro de una sesión de Hyprland, heredar sus variables hacía fallar --verify-config
    out="$(cd "$C/hypr" && env -i HOME="$H" PATH=/usr/bin:/bin XDG_RUNTIME_DIR="$T/run" timeout 60 Hyprland --verify-config -c "$C/hypr/hyprland.lua" 2>&1)"
    if [[ "$out" == *"config ok"* ]]; then ok "Hyprland valida la configuración instalada"
    else mal "Hyprland rechaza la configuración:"; echo "$out" | grep -vE '^\s*$|DEBUG' | tail -8; fi
else
    echo "  · Hyprland no está instalado: no se valida la configuración"
fi

# ventanas flotantes (Ajustes rápidos → Mosaico auto apagado): Hyprland tiene que aceptar la regla
if command -v Hyprland >/dev/null; then
    "${E[@]}" bash "$H/.local/bin/irokai" _mosaico no >/dev/null 2>&1
    out="$(cd "$C/hypr" && env -i HOME="$H" PATH=/usr/bin:/bin XDG_RUNTIME_DIR="$T/run" timeout 60 Hyprland --verify-config -c "$C/hypr/hyprland.lua" 2>&1)"
    [[ "$out" == *"config ok"* ]] && ok "ventanas flotantes: Hyprland acepta la regla" || { mal "ventanas flotantes: Hyprland rechaza la regla"; echo "$out" | grep -iE "error|mosaico" | tail -5; }
    "${E[@]}" bash "$H/.local/bin/irokai" _mosaico si >/dev/null 2>&1
fi

echo "── Comandos de solo lectura"
for cmd in "estado" "fondo categorias" "estilo lista" "rendimiento" "canal" "apps" "version" "animado lista"; do
    # shellcheck disable=SC2086
    out="$("${E[@]}" bash "$H/.local/bin/irokai" $cmd 2>&1)"; rc=$?
    if [ $rc -ne 0 ] || grep -qE "Traceback|syntax error|command not found|unbound variable" <<< "$out"; then mal "irokai $cmd (código $rc)"; echo "$out" | tail -3
    else ok "irokai $cmd"; fi
done

echo "── Desinstalar"
if "${E[@]}" bash "$REPO/uninstall.sh" --si </dev/null > "$T/desinstalar.log" 2>&1; then ok "uninstall.sh termina bien"; else mal "uninstall.sh falla"; tail -10 "$T/desinstalar.log"; fi
[ -e "$H/.local/bin/irokai" ] && mal "queda el comando irokai" || ok "comandos quitados"
[ -e "$C/quickshell/irokai" ] && mal "queda Irokai Shell en ~/.config/quickshell" || ok "Irokai Shell quitado"
grep -q "irokai" "$C/hypr/config/autostart.lua" 2>/dev/null && mal "autostart sigue llamando a Irokai" || ok "autostart limpio"
grep -q 'hl.exec_cmd("noctalia")' "$C/hypr/config/autostart.lua" 2>/dev/null && ok "Noctalia arranca sola" || mal "Noctalia no arrancaría"
grep -qE '_gancho-fondo|_evento' "$C/noctalia/config.toml" 2>/dev/null && mal "quedan ganchos de Irokai en Noctalia" || ok "Noctalia sin ganchos de Irokai"
grep -q '\.local/bin/irokai' "$C/noctalia/config.toml" 2>/dev/null && { mal "Noctalia sigue llamando al comando borrado"; grep -n '\.local/bin/irokai' "$C/noctalia/config.toml" | head -5; } || ok "Noctalia no llama a Irokai"
# Irokai 3 ya no escribe la configuración de Noctalia: solo se mira si existe (la de la base de CachyOS)
if [ -f "$C/noctalia/config.toml" ]; then grep -q 'action = "lock"' "$C/noctalia/config.toml" && ok "la sesión se sigue bloqueando sola" || mal "sin bloqueo por inactividad"
else ok "Noctalia sin configuración de Irokai (la de la base no se toca)"; fi
if command -v Hyprland >/dev/null; then
    # entorno limpio: dentro de una sesión de Hyprland, heredar sus variables hacía fallar --verify-config
    out="$(cd "$C/hypr" && env -i HOME="$H" PATH=/usr/bin:/bin XDG_RUNTIME_DIR="$T/run" timeout 60 Hyprland --verify-config -c "$C/hypr/hyprland.lua" 2>&1)"
    [[ "$out" == *"config ok"* ]] && ok "Hyprland valida la configuración tras desinstalar" || { mal "configuración rota tras desinstalar"; echo "$out" | tail -5; }
fi

[ -n "${IROKAI_CONSERVAR:-}" ] && echo "  · carpeta de la prueba: $T" || rm -rf "$T"
echo; [ "$fallos" -eq 0 ] && echo "✔ Instalación y desinstalación correctas" || echo "✘ $fallos fallo(s)"
exit $(( fallos > 0 ))
