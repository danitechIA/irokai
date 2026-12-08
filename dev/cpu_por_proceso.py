#!/usr/bin/env python3
"""CPU de cada programa durante N segundos (suma de sus procesos), en % de un núcleo y del total.
Uso: dev/cpu_por_proceso.py [segundos=20]"""
import os, sys, time
seg = float(sys.argv[1]) if len(sys.argv) > 1 else 20
def foto():
    d = {}
    for p in os.listdir("/proc"):
        if p.isdigit():
            try:
                s = open(f"/proc/{p}/stat").read(); r = s.rsplit(")", 1)[1].split()
                d[p] = (s[s.index("(") + 1:s.rindex(")")], int(r[11]) + int(r[12]))
            except Exception:
                pass
    return d
a = foto(); time.sleep(seg); b = foto(); hz = os.sysconf("SC_CLK_TCK"); n = os.cpu_count(); total = {}
for p, (c, t) in b.items():
    if p in a: total[c] = total.get(c, 0) + t - a[p][1]
for c, t in sorted(total.items(), key=lambda x: -x[1])[:15]:
    print(f"{c:24} {t / hz / seg * 100:5.1f} % de un núcleo   {t / hz / seg * 100 / n:5.2f} % del total")
