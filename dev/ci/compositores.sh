#!/usr/bin/env bash
# Irokai con cada compositor, como en un equipo de verdad: la configuración que escribe «irokai compositor preparar», su arranque,
# sus atajos con un teclado (virtual), escritorios, minimizar, avisos, captura y bloqueo. Sin pantalla y sin tarjeta gráfica.
#   dev/ci/compositores.sh [sway niri labwc wayfire]        COMP_RAIZ=<carpeta>: compositores sin instalar · SALIDA=<carpeta>
# Lo lanza dev/publico/ci.yml en cada cambio (22/12/2026); en local, en la jaula de dev/probar-compositor.sh.
set -uo pipefail
AQUI="$(cd "$(dirname "$0")" && pwd)"; SALIDA="${SALIDA:-$(mktemp -d)}"; mkdir -p "$SALIDA"; fallos=0
[ $# -gt 0 ] || set -- sway niri labwc wayfire
for c in "$@"; do COMP_REAL=1 COMP_SIN_GPU=1 COMP_SIN_RED="${COMP_SIN_RED-1}" COMP_MAX="${COMP_MAX:-100}" "$AQUI/../probar-compositor.sh" "$c" "$SALIDA/$c" "$AQUI/compositores-dentro.sh" > "$SALIDA/$c.txt" 2>&1 & done; wait
for c in "$@"; do
    echo "── $c"; tail -n 3 "$SALIDA/$c.txt"; cat "$SALIDA/$c/resultado" 2>/dev/null
    if ! grep -q "^fin$" "$SALIDA/$c/resultado" 2>/dev/null; then echo "  ✘ no llegó al final"; tail -n 25 "$SALIDA/$c/$c-compositor.log" "$SALIDA/$c/$c.log" 2>/dev/null; fallos=$((fallos + 1))
    elif grep -q "✘" "$SALIDA/$c/resultado"; then fallos=$((fallos + 1)); fi
    grep -aE "TypeError|ReferenceError|is not a type|Unable to assign" "$SALIDA/$c/$c.log" 2>/dev/null | sort | uniq -c | head -5 | grep . && { echo "  ✘ errores en el registro del escritorio"; fallos=$((fallos + 1)); }
done
[ "$fallos" -eq 0 ] && echo "TODO BIEN" || { echo "✘ $fallos con fallos (fotos y registros en $SALIDA)"; exit 1; }
