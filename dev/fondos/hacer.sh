#!/bin/bash
# Compila el motor de los fondos en dist/fondos/motor (solo para desarrollo: los equipos reciben las imágenes ya dibujadas).
set -e -o pipefail; cd "$(dirname "$0")"; S=../../dist/fondos; mkdir -p $S
for f in *.cpp; do o=$S/${f%.cpp}.o; if [ ! -e $o ] || [ $f -nt $o ] || [ -n "$(find . -name '*.h' -newer $o)" ]; then nice g++ -O3 -march=native -ffast-math -fopenmp -std=c++20 -c $f -o $o || exit 1; fi; done
g++ -fopenmp $S/*.o -o $S/motor
