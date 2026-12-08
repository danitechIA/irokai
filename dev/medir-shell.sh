#!/bin/bash
# Memoria y CPU de Irokai Shell en reposo (y con un panel abierto si se pide). Uso: dev/medir-shell.sh [panel]
cd "$(dirname "$0")/../shell" || exit 1
__EGL_VENDOR_LIBRARY_FILENAMES=/usr/share/glvnd/egl_vendor.d/50_mesa.json QSG_RENDER_LOOP=basic IROKAI_DEV=1 qs -p "$PWD" >/dev/null 2>&1 &
pid=$!; sleep 6
rss() { awk '/VmRSS/{printf "%.0f MB", $2/1024}' /proc/$pid/status; }
t1=$(awk '{print $14+$15}' /proc/$pid/stat); sleep 10; t2=$(awk '{print $14+$15}' /proc/$pid/stat)
echo "reposo: $(rss) · CPU $(python3 -c "print(round(($t2-$t1)/10,1))")% (10 s)"
if [ -n "$1" ]; then
  qs -p "$PWD" ipc call panel abrir "$1" "" >/dev/null; sleep 4
  t1=$(awk '{print $14+$15}' /proc/$pid/stat); sleep 5; t2=$(awk '{print $14+$15}' /proc/$pid/stat)
  echo "con «$1» abierto: $(rss) · CPU $(python3 -c "print(round(($t2-$t1)/5,1))")%"
  qs -p "$PWD" ipc call panel cerrar >/dev/null; sleep 4; echo "tras cerrarlo: $(rss)"
fi
kill $pid
