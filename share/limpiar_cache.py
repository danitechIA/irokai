#!/usr/bin/env python3
"""Borra de la caché de Irokai lo que pertenece a fondos que ya no existen (copias a tamaño de pantalla,
miniaturas, tarjetas del selector, fotogramas y copias en vídeo de los GIF).
Uso: limpiar_cache.py <carpeta fondos> [--simular]   → imprime cuántos archivos y MB libera."""
import json, os, subprocess, sys

walls = sys.argv[1]; simular = "--simular" in sys.argv
# carpeta de fondos ausente o vacía (disco sin montar, carpeta movida): no se borra nada, todo parecería «sobrante»
if not os.path.isdir(walls) or not any(True for _ in os.scandir(walls)):
    print("0 0.0"); sys.exit(0)
cache = os.path.expanduser("~/.cache/irokai"); estado = os.path.expanduser("~/.local/state/irokai")
aqui = os.path.dirname(os.path.abspath(__file__))
sobran = []

def recorrer(base):
    for d, _, fs in os.walk(base):
        for f in fs:
            if not f.startswith("."):              # archivos internos (.version…)
                yield os.path.join(d, f)

# copias a tamaño de pantalla y miniaturas: misma ruta relativa que el original (las miniaturas, en .jpg)
for sub, mismo_nombre in (("pantalla", True), ("miniaturas", False)):
    base = os.path.join(cache, sub)
    for p in recorrer(base):
        rel = os.path.relpath(p, base)
        if mismo_nombre:
            ok = os.path.exists(os.path.join(walls, rel))
        else:
            raiz = os.path.join(walls, os.path.splitext(rel)[0])
            d = os.path.dirname(raiz)
            ok = os.path.isdir(d) and any(os.path.splitext(f)[0] == os.path.basename(raiz) for f in os.listdir(d))
        ok or sobran.append(p)

# fotogramas y copias de GIF: por nombre base del vídeo
anim = os.path.join(walls, "animados")
bases = {os.path.splitext(f)[0] for f in os.listdir(anim)} if os.path.isdir(anim) else set()
for base in (os.path.join(estado, "fotogramas"), os.path.join(cache, "animados")):
    for p in recorrer(base):
        os.path.splitext(os.path.basename(p))[0] in bases or sobran.append(p)

# tarjetas del selector: las que corresponden a la lista actual de fondos
# Si la lista falla o la carpeta de fondos no está (disco sin montar), NO se borra nada: antes una lista vacía
# por error se tomaba como «no hay fondos» y se iban todas las tarjetas, copias y miniaturas.
r = subprocess.run(["python3", os.path.join(aqui, "fondos_lista.py"), walls, os.path.join(cache, "miniaturas"), ""],
                   capture_output=True, text=True, timeout=120)
try: lista = json.loads(r.stdout)["fondos"] if r.returncode == 0 else None
except ValueError: lista = None
if lista is None or not lista or not os.path.isdir(walls):
    print("0 0.0"); sys.exit(0)
validas = set()
for f in lista:
    for clave in {f.get("m") or "", f.get("o") or ""} - {""}:
        validas.add(os.path.splitext(clave.replace("/", "_").replace(" ", "_"))[0] + ".png")
for p in recorrer(os.path.join(cache, "tarjetas")):
    if p.endswith(".png") and os.path.basename(p) not in validas:
        sobran.append(p)

if "--lista" in sys.argv: print("\n".join(sobran))
mb = sum(os.path.getsize(p) for p in sobran if os.path.exists(p)) / 1e6
if not simular:
    for p in sobran:
        try: os.remove(p)
        except OSError: pass
print(f"{len(sobran)} {mb:.1f}")
