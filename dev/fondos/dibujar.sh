#!/bin/bash
# Dibuja los fondos fijos a 4K, sin pérdida y con 16 bits, en dist/fondos/maestros (uno detrás de otro, 4 hilos, prioridad mínima).
#   dev/fondos/dibujar.sh [escena…]   sin nombres: todos. Después, dev/fondos/comprimir.sh los deja listos en share/originales/
set -e; cd "$(dirname "$0")"; ./hacer.sh; D=../../dist/fondos; mkdir -p $D/maestros; cp $D/motor $D/motor-final
[ $# -gt 0 ] || set -- $($D/motor-final)
for e in "$@"; do s=$(date +%s); nice -n 19 $D/motor-final "$e" $D/temporal.ppm 1 "${HILOS:-4}"; nice -n 19 ffmpeg -nostdin -loglevel error -y -i $D/temporal.ppm -threads 4 $D/maestros/"$e".png; echo "$e $(($(date +%s) - s)) s"; done
rm -f $D/temporal.ppm
