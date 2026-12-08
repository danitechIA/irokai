#!/bin/bash
# Arranca Irokai Shell unos segundos junto a lo que haya (modo desarrollo: no reserva sitio) y enseña los avisos y errores de QML.
# Uso: dev/probar-shell.sh [segundos] [orden ipc…]
cd "$(dirname "$0")/../shell" || exit 1
seg="${1:-5}"; shift
log="${TMPDIR:-/tmp}/irokai-shell-prueba.log"
__EGL_VENDOR_LIBRARY_FILENAMES=/usr/share/glvnd/egl_vendor.d/50_mesa.json QSG_RENDER_LOOP=basic __EGL_VENDOR_LIBRARY_FILENAMES=/usr/share/glvnd/egl_vendor.d/50_mesa.json QSG_RENDER_LOOP=basic IROKAI_DEV=1 timeout "$seg" qs -p "$PWD" --no-duplicate >"$log" 2>&1 &
pid=$!
if [ $# -gt 0 ]; then sleep 2; qs -p "$PWD" ipc call "$@"; fi
wait $pid
grep -E "WARN|ERROR|error|TypeError|ReferenceError|not defined|Cannot" "$log" | grep -v "^$" | head -40
echo "--- $(grep -c . "$log") líneas de registro en $log"
