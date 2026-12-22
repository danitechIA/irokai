#!/usr/bin/env python3
"""Removes from Irokai's cache whatever belongs to wallpapers that no longer exist (screen-size copies,
thumbnails, frames and video copies of GIFs).
Usage: limpiar_cache.py <wallpapers folder> [--simular]   → prints how many files and MB it frees."""
import os, sys

walls = sys.argv[1]; simular = "--simular" in sys.argv
# missing or empty wallpapers folder (unmounted disk, moved folder): delete nothing, everything would look orphaned
if not os.path.isdir(walls) or not any(True for _ in os.scandir(walls)):
    print("0 0.0"); sys.exit(0)
cache = os.path.expanduser("~/.cache/irokai"); estado = os.path.expanduser("~/.local/state/irokai")
sobran = []

def recorrer(base):
    for d, _, fs in os.walk(base):
        for f in fs:
            if not f.startswith("."):              # internal files (.version…)
                yield os.path.join(d, f)

# screen-size copies and thumbnails: same relative path as the original (thumbnails as .jpg)
for sub, mismo_nombre in (("pantalla", True), ("miniaturas", False)):
    base = os.path.join(cache, sub)
    for p in recorrer(base):
        rel = os.path.relpath(p, base)
        if mismo_nombre:
            ok = os.path.exists(os.path.join(walls, rel))
        else:
            # "a.png.jpg" is a.png's (miniatura.py); "a.jpg" is a.jpg's, or that of the only "a.*" if 3.0 made it
            raiz = os.path.join(walls, os.path.splitext(rel)[0])
            d = os.path.dirname(raiz)
            ok = os.path.exists(raiz) or os.path.isdir(d) and any(os.path.splitext(f)[0] == os.path.basename(raiz) for f in os.listdir(d))
        ok or sobran.append(p)

# frames and GIF copies: by the video's name, wherever it is (the picker lists the videos of every folder)
nombres = {f for _, _, fs in os.walk(walls) for f in fs}
# frames are "<folder>/<whole name of the video>.png"; those of 3.0 (loose, without the extension) go, except the one on screen
fot = os.path.join(estado, "fotogramas")
def texto(f):
    try: return open(f, encoding="utf-8", errors="replace").read()
    except OSError: return ""
puesto = texto(os.path.join(estado, "fondo-pantallas.json")) + texto(os.path.join(estado, ".rapido-ultimo"))
for p in recorrer(fot):
    ok = p in puesto if os.path.dirname(p) == fot else os.path.basename(p)[:-4] in nombres
    ok or sobran.append(p)
# light copies: "<folder>/<whole name of the video>.mp4" (a ".tmp.mp4" is being made right now)
for p in recorrer(os.path.join(cache, "animados")):
    n = os.path.basename(p)
    n.endswith(".tmp.mp4") or n[:-4] in nombres or sobran.append(p)

if "--lista" in sys.argv: print("\n".join(sobran))
mb = sum(os.path.getsize(p) for p in sobran if os.path.exists(p)) / 1e6
if not simular:
    for p in sobran:
        try: os.remove(p)
        except OSError: pass
print(f"{len(sobran)} {mb:.1f}")
