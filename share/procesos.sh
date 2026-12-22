#!/bin/sh
# Procesos para el monitor (Ctrl+Mayús+Esc): pid ppid yo|otro tics %cpu rss nombre. Los tics son la CPU gastada desde que
# arrancó (centésimas): el gasto de ahora sale de restar dos lecturas, porque el %cpu de ps es la media de toda su vida.
# El núcleo corta el nombre a 15 letras («plasma-browser-»): entonces se completa con el programa de su línea de órdenes,
# si empieza igual. De quién es se mira por el número de usuario: $USER puede faltar o no ser el de la sesión.
ps -eo pid=,ppid=,euid=,%cpu=,rss=,comm= --sort=-%cpu | awk -v yo="$(id -u)" '{ n = $0; sub(/^ *[0-9]+ +[0-9]+ +[^ ]+ +[0-9.]+ +[0-9]+ /, "", n)
  if (length(n) == 15) { c = "tr \"\\000\" \"\\n\" < /proc/" $1 "/cmdline 2>/dev/null | head -1"; a = ""; c | getline a; close(c)
    sub(/.*\//, "", a); if (index(a, n) == 1 && a !~ / /) n = a }
  f = "/proc/" $1 "/stat"; s = ""; getline s < f; close(f); sub(/.*\) /, "", s); split(s, e, " ")
  print $1, $2, ($3 == yo ? "yo" : "otro"), e[12] + e[13], $4, $5, n }'
