#!/bin/bash
# Corre dentro del compositor (lo carga dev/probar-compositor.sh): cada línea de «resultado» es una comprobación.
exec >"$SAL/resultado" 2>&1
IP() { LC_ALL=C.UTF-8 $QS ipc call "$@"; }      # (GitHub's container has no es_ES: Qt would print its warning among the answers)
escena() { IP pruebaUI escena | python3 -c "import json,sys; e=json.load(sys.stdin); print($1)"; }
# espera <qué> <valor> <orden…>: up to 6 s (without a graphics card everything is slower)
espera() { local d="$1" q="$2" v=; shift 2; for _ in $(seq 30); do v="$("$@" 2>/dev/null)"; [ "$v" = "$q" ] && { echo "  ✔ $d"; return 0; }; sleep 0.2; done; echo "  ✘ $d: «$v» en vez de «$q»"; return 1; }
ventana() { kitty -o confirm_os_window_close=0 --class "$1" -T "$1" sh -c "${2:-sleep 90}" >/dev/null 2>&1 & }
case "$COMP" in labwc) M=generico ;; *) M=$COMP ;; esac
espera "arranca solo y reconoce el compositor" "$M" escena 'e["motor"]'; foto escritorio
while read -r t p; do atajo "$t"; espera "$t → $p" "$p" IP panel estado; IP panel cerrar >/dev/null; espera_nada() { [ -z "$(IP panel estado)" ]; }; for _ in 1 2 3 4 5 6 7 8; do espera_nada && break; sleep 0.15; done; done <<A
super+space lanzador
super+m centro
super+a notificaciones
super+x rapidos
super+alt+c sesion
super+ctrl+n fondos
ctrl+shift+Escape sistema
A
ventana uno 'head -n1 > "$HOME/escrito"; sleep 90'; espera "ve una ventana nueva, en su escritorio" "uno 1 True" escena '" ".join(str(x) for v in e["v"] for x in (v["c"], v["w"], v["d"] == e["a"]))'
D="$(escena 'e["v"][0]["d"]')"
notify-send -t 8000 -a Prueba Hola; espera "recibe los avisos" 1 IP notificaciones cuantas; sleep 0.5
atajo h o l a Return; espera "un aviso no quita el teclado" hola cat "$HOME/escrito"
IP pruebaUI hypr irEscritorio 2 '' >/dev/null; espera "cambia de escritorio" 2 escena '[m["a"] for m in e["m"]][0]'
espera "la ventana sigue en el suyo" 1 escena 'e["v"][0]["w"]'
IP pruebaUI hypr enfocar "$D" '' >/dev/null; espera "vuelve al enfocarla" "1 $D" escena 'str(e["m"][0]["a"])+" "+str(e["a"])'
if [ "$COMP" != labwc ]; then IP pruebaUI hypr moverSinSeguir 2 "$D" >/dev/null; espera "manda una ventana a otro escritorio" 2 escena 'e["v"][0]["w"]'
    IP pruebaUI hypr enfocar "$D" '' >/dev/null; espera "y va con ella" 2 escena 'e["m"][0]["a"]'; fi
if [ "$COMP" = niri ]; then espera "niri no minimiza, y lo dice" no IP pantalla minimizar
else IP pantalla minimizar >/dev/null; espera "minimiza" None escena 'e["v"][0]["w"]'; IP pantalla restaurar >/dev/null; espera "y restaura" "$D" escena 'e["a"]'; fi
"$REPO/bin/irokai" captura pantalla >/dev/null 2>&1; espera "guarda una captura" si sh -c 'find "$HOME" -name "captura-*.png" -size +2k | grep -q . && echo si'
IP pruebaUI hypr cerrar "$D" '' >/dev/null; espera "cierra la ventana" 0 escena 'len(e["v"])'
atajo super+l; espera "super+l bloquea la pantalla" bloqueada IP sesion estado; foto bloqueo
echo fin
