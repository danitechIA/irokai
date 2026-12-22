# Guion para dev/probar-compositor.sh: abre los paneles de $PULSAR («panel:argumento …»), pulsa en una rejilla de puntos por toda la
# pantalla (cada $PASO px dentro de $ZONA = x1,y1,x2,y2) y vuelve a abrir el panel si se cierra. Lo que importa es el registro:
# TypeError, bucles… que no salen hasta que alguien toca ese botón. Se usa con dev/pulsar-todo.sh.
IFS=, read -r x1 y1 x2 y2 <<< "${ZONA:-0,0,1920,1080}"; n=0
for t in $PULSAR; do
    p="${t%%:*}"; a="${t#*:}"; [ "$a" = "$t" ] && a=""
    echo "== $p $a" >> "$SAL/$COMP.log"; $QS ipc call panel cerrar >/dev/null; $QS ipc call panel abrir "$p" "$a" >/dev/null; sleep 0.9
    # $BAJAR: muescas de rueda antes de empezar, para llegar a lo que no se ve al abrir
    [ -n "${BAJAR:-}" ] && { echo "$(((x1 + x2) / 2 + 100)) $(((y1 + y2) / 2))" >&9; for _ in $(seq "$BAJAR"); do echo "rueda 1" >&9; sleep 0.05; done; sleep 0.5; }
    foto "antes-$p-$a"
    for y in $(seq $((y1 + PASO / 2)) "$PASO" "$y2"); do for x in $(seq $((x1 + PASO / 2)) "$PASO" "$x2"); do
        echo "$x $y" >&9; echo clic >&9; n=$((n + 1)); sleep 0.24
        [ $((n % 3)) = 0 ] && { [ "$($QS ipc call panel estado 2>/dev/null)" = "$p" ] || $QS ipc call panel abrir "$p" "$a" >/dev/null; }
    done; done
    sleep 1.3; foto "despues-$p-$a"
done
