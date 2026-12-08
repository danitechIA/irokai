#!/usr/bin/env python3
"""Qué procesos se lanzan solos en reposo (sondeos ocultos que gastan CPU sin verse en top).
Uso: dev/procesos_nuevos.py [segundos=30]"""
import collections, os, sys, time
seg = float(sys.argv[1]) if len(sys.argv) > 1 else 30
vistos = set(os.listdir("/proc")); n = collections.Counter(); fin = time.time() + seg
while time.time() < fin:
    for p in os.listdir("/proc"):
        if p.isdigit() and p not in vistos:
            vistos.add(p)
            try:
                cmd = open(f"/proc/{p}/cmdline").read().replace("\0", " ")[:100]
                padre = open(f"/proc/{p}/stat").read().rsplit(")", 1)[1].split()[1]
                n[(open(f"/proc/{padre}/comm").read().strip(), cmd or open(f"/proc/{p}/comm").read().strip())] += 1
            except Exception:
                pass
    time.sleep(0.01)
for (padre, cmd), k in n.most_common(15):
    print(f"{k:5}  {padre:14} {cmd}")
