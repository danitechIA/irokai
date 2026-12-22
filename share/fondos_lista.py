#!/usr/bin/env python3
"""Wallpaper list for the picker (Super + hold N), as JSON.
Usage: fondos_lista.py <wallpapers folder> <thumbnails folder> <current wallpaper>
Output: {"actual": index, "fondos": [{"o": original, "g": screen-size copy (if any), "c": category, "n": name, "m": thumbnail, "v": video, "f": favourite, "t": date (for "newest")}]}
Hidden wallpapers (~/.config/irokai/fondos-ocultos) are left out; favourites (fondos-favoritos) carry "f": true.
Videos and GIFs (animated wallpapers) use their frame from ~/.local/state/irokai/fotogramas as thumbnail."""
import json
import os
import re
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import miniatura

orig, mini, actual = sys.argv[1], sys.argv[2], (sys.argv[3] if len(sys.argv) > 3 else "")
EXT = (".jpg", ".jpeg", ".png", ".webp")
VID = (".mp4", ".webm", ".mkv", ".mov", ".gif")
FOTOGRAMAS = os.path.expanduser("~/.local/state/irokai/fotogramas")
try:   # each wallpaper's dominant colour (colores_fondos.py), for the picker's colour filter
    COLORES = json.load(open(os.path.expanduser("~/.cache/irokai/colores.json")))
    if not isinstance(COLORES, dict): COLORES = {}
except Exception:
    COLORES = {}
# screen-size copies (pantalla.py, same relative path): the carousel's centre card uses them instead of the original
# (a 4K PNG is decoded in full, with no downscale on load: ~0.5 s of CPU every time it reached the centre)
PANT = os.path.join(os.path.dirname(os.path.normpath(mini)), "pantalla")
CFG = os.path.join(os.environ.get("XDG_CONFIG_HOME", os.path.expanduser("~/.config")), "irokai")


def rutas(nombre):
    # errors="replace": a damaged file (bytes that aren't UTF-8) used to break the whole list and leave the picker empty
    try: return {l.rstrip("\n") for l in open(os.path.join(CFG, nombre), encoding="utf-8", errors="replace") if l.strip()}
    except OSError: return set()


OCULTOS, FAVORITOS = rutas("fondos-ocultos"), rutas("fondos-favoritos")
lista = []
for d, ds, fs in os.walk(orig):
    ds[:] = [x for x in ds if not x.startswith(".")]   # hidden folders (e.g. .originales-4k)
    for f in sorted(fs):
        video = f.lower().endswith(VID)
        if not (video or f.lower().endswith(EXT)):
            continue
        p = os.path.join(d, f)
        if p in OCULTOS:
            continue
        rel = os.path.relpath(p, orig)
        cat = rel.split(os.sep)[0] if os.sep in rel else "sueltos"
        if video:
            m = os.path.join(FOTOGRAMAS, os.path.basename(os.path.normpath(d)), f + ".png")      # (ruta_fotograma in 52-animated.sh)
        else:
            m = os.path.join(mini, miniatura.nombre(rel))
            if not os.path.exists(m): m = os.path.join(mini, miniatura.antigua(orig, rel) or miniatura.nombre(rel))
        nombre = os.path.splitext(f)[0].replace("_", " ").replace("-", " ").strip() or f
        if video:
            nombre = re.sub(r"\s*(moewalls com|live wallpaper|wallpaper)\b", "", nombre).strip()
        try:
            mt = int(os.path.getmtime(p))
            if os.path.getsize(p) == 0: continue   # empty (half-finished download): not an image
        except OSError: continue   # broken link or a file that disappears while listing: skipped instead of breaking the whole list
        g = "" if video else os.path.join(PANT, rel)
        col = COLORES.get(p) if isinstance(COLORES.get(p), dict) else {}
        lista.append({"o": p, "g": g if g and os.path.exists(g) else "", "c": cat, "n": nombre[:60], "m": m if os.path.exists(m) else "", "v": video, "k": col.get("c", ""), "f": p in FAVORITOS, "p": col.get("p", []),
                      "t": mt})
lista.sort(key=lambda x: (x["c"], x["n"].lower()))
idx = next((i for i, x in enumerate(lista) if x["o"] == actual), 0)
print(json.dumps({"actual": idx, "fondos": lista}, ensure_ascii=False))
