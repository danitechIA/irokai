#!/bin/bash
# Recorrido visual de Irokai Shell dentro del Hyprland anidado: abre cada panel, manda avisos, bloquea… y hace capturas.
# Uso (lo llama dev/prueba-anidada.sh): dev/recorrido-shell.sh <carpeta de capturas>
D="${1:-/tmp/irokai-anidado}"; cd "$(dirname "$0")/../shell" || exit 1
python3 ../dev/mpris-falso.py "Irokai Lo-Fi" "Atardecer en Kioto" 44 >/dev/null 2>&1 & MUSICA=$!
ipc() { qs -p "$PWD" ipc call "$@" >/dev/null 2>&1; }
foto() { sleep "${2:-1.3}"; grim "$D/$1.png"; }
sleep 1; foto 00-escritorio 0.5
for p in centro rapidos lanzador hoy fondos rueda sistema atajos vista sesion notificaciones; do
    ipc panel abrir "$p" ""; foto "10-$p" 1.6; ipc panel cerrar; sleep 0.6
done
ipc panel abrir centro apariencia; foto 20-centro-apariencia 1.4; ipc panel abrir centro ajustes; foto 21-centro-ajustes 1.2; ipc panel cerrar
ipc panel abrir lanzador "2*21"; foto 22-lanzador-calculo 1.4; ipc panel cerrar
notify-send -a "Prueba" "Aviso de prueba" "Texto del aviso con <b>negrita</b>" ; notify-send -u critical -a "Batería" "Batería baja" "Queda un 5 %"; foto 30-avisos 1.2
ipc aviso mostrar "Estética Samurái" "Colores y sonidos del fondo" palette; foto 31-toast 0.5
ipc widgets editar; foto 40-widgets-edicion 1.2; ipc widgets editar
ipc panel abrir letras ""; foto 45-letras 4; ipc panel cerrar; sleep 0.6
ipc sesion bloquear; foto 50-bloqueo 1.5
kill $MUSICA 2>/dev/null
