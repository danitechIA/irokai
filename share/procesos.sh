#!/bin/sh
# Procesos para el monitor (Ctrl+Mayús+Esc): pid ppid usuario %cpu rss nombre, por CPU. El núcleo corta el nombre a
# 15 letras («plasma-browser-»): entonces se completa con el programa de su línea de órdenes, si empieza igual.
ps -eo pid=,ppid=,user:32=,%cpu=,rss=,comm= --sort=-%cpu | awk '{ n = $0; sub(/^ *[0-9]+ +[0-9]+ +[^ ]+ +[0-9.]+ +[0-9]+ /, "", n)
  if (length(n) == 15) { c = "tr \"\\000\" \"\\n\" < /proc/" $1 "/cmdline 2>/dev/null | head -1"; a = ""; c | getline a; close(c)
    sub(/.*\//, "", a); if (index(a, n) == 1 && a !~ / /) $0 = substr($0, 1, length($0) - 15) a }
  print }'
