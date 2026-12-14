#!/usr/bin/env bash
# dev/ci/raton.sh inside the nested Hyprland (AISLAR=1 dev/prueba-anidada.sh): the welcome and widget inspector load the
# shell's services, which need a real Wayland session. Result in $SALIDA/raton.txt.
cd "$(dirname "$0")/../.."
QT_QPA_PLATFORM_RATON=wayland dev/ci/raton.sh > "${SALIDA:-/tmp/irokai-anidado}/raton.txt" 2>&1
echo "exit=$?" >> "${SALIDA:-/tmp/irokai-anidado}/raton.txt"
