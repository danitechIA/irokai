#!/bin/bash
# Pulsa de verdad en todos los puntos de los paneles, dentro de jaulas sin pantalla ni internet, y enseña los errores que salen.
#   COMP_RAIZ=<compositores> dev/pulsar-todo.sh <carpeta de salida> "<panel[:argumento]>;<x1,y1,x2,y2>;<paso>[;<ajuste>=<valor> …]" …
# Cada encargo va en su jaula, 3 a la vez (no subirlo: con 5 o 6 se pasa del 30 % del equipo) (≈ 0,25 s por punto: 200 puntos por encargo es un minuto).
cd "$(dirname "$0")/.." || exit 1; SAL="$(mkdir -p "$1" && cd "$1" && pwd)"; shift; i=0
# one batch at a time on the whole computer: two at once took the load to 22 (22/12/2026)
exec 7> "/tmp/irokai-pulsar-$(id -u).cerrojo"; flock 7
uno() {
    IFS=';' read -r p zona paso ajustes <<< "$2"; d="$SAL/$1"; mkdir -p "$d"; : > "$d/ordenes.txt"
    { for a in $ajustes; do echo "\$QS ipc call ajuste poner ${a%%=*} '${a#*=}' >/dev/null"; done
      echo "BAJAR=${BAJAR:-}"; echo "PULSAR='$p' ZONA=$zona PASO=${paso:-40}"; echo ". '$PWD/dev/pulsar-panel.sh'"; } > "$d/guion.sh"
    r="$(COMP_SIN_RED=1 COMP_MAX="${COMP_MAX:-110}" dev/probar-compositor.sh sway "$d" "$d/guion.sh" 2>&1)"
    m="$(grep -aE "TypeError|ReferenceError|RangeError|SyntaxError|Error:|loop detected|Cannot |Unable to assign|is not a function|panic|SIGSEGV|^✘" "$d/sway.log" | sed 's/\x1b\[[0-9;]*m//g; s/0x[0-9a-f]*//g' | grep -v "DBus\|D-Bus\|PipeWire\|pipewire" | cut -c1-230 | sort | uniq -c | sort -rn | head -12)"
    case "$r" in *✔*) ;; *) m="$m"$'\n'"  $r" ;; esac
    o="$(cut -d' ' -f1-3 "$d/ordenes.txt" | sort | uniq -c | sort -rn | head -6 | sed 's/^ */    pidió ×/')"
    printf '%s %s\n%s%s\n' "$([ -z "$m" ] && echo ✔ || echo ✘)" "$2" "$m${m:+$'\n'}" "$o"
}
export -f uno; export SAL
for e in "$@"; do i=$((i + 1)); printf '%s\0%s\0' "$i" "$e"; done | xargs -0 -n2 -P"${PULSAR_TAREAS:-3}" bash -c 'uno "$1" "$2"' _
