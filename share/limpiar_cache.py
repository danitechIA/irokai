#!/usr/bin/env python3
"""Removes from Irokai's cache whatever belongs to wallpapers that no longer exist (screen-size copies,
thumbnails, picker cards, frames and video copies of GIFs).
Usage: limpiar_cache.py <wallpapers folder> [--simular]   → prints how many files and MB it frees."""
import json, os, subprocess, sys

walls = sys.argv[1]; simular = "--simular" in sys.argv
# missing or empty wallpapers folder (unmounted disk, moved folder): delete nothing, everything would look orphaned
if not os.path.isdir(walls) or not any(True for _ in os.scandir(walls)):
    print("0 0.0"); sys.exit(0)
cache = os.path.expanduser("~/.cache/irokai"); estado = os.path.expanduser("~/.local/state/irokai")
aqui = os.path.dirname(os.path.abspath(__file__))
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
            raiz = os.path.join(walls, os.path.splitext(rel)[0])
            d = os.path.dirname(raiz)
            ok = os.path.isdir(d) and any(os.path.splitext(f)[0] == os.path.basename(raiz) for f in os.listdir(d))
        ok or sobran.append(p)

# frames and GIF copies: by the video's base name
anim = os.path.join(walls, "animados")
bases = {os.path.splitext(f)[0] for f in os.listdir(anim)} if os.path.isdir(anim) else set()
for base in (os.path.join(estado, "fotogramas"), os.path.join(cache, "animados")):
    for p in recorrer(base):
        os.path.splitext(os.path.basename(p))[0] in bases or sobran.append(p)

# picker cards: the ones matching the current wallpaper list
# If the list fails or the wallpapers folder isn't there (unmounted disk), NOTHING is deleted: an empty list by
# mistake would read as "no wallpapers" and wipe every card, copy and thumbnail.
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
