#!/bin/bash
# Todas las filas del Centro (dev/probar-centro.py) dentro del Hyprland anidado y AISLADO: nada del HOME real.
# Uso: dev/probar-centro-aislado.sh [filtro] [--salida carpeta]   (tarda ~10-15 min con todas)
cd "$(dirname "$0")/.." || exit 1
R="$PWD"; SAL="${SALIDA:-/tmp/irokai-centro-aislado}"; mkdir -p "$SAL"
export AISLAR=1 SALIDA="$SAL/anidado"
dev/prueba-anidada.sh "${SEGUNDOS:-1500}" env IROKAI_QS_RUTA="$R/shell" IROKAI_LOG="$SAL/anidado/shell.log" IROKAI_BIN="$R/bin/irokai" \
    python3 "$R/dev/probar-centro.py" "$@" --salida "$SAL"
