#!/usr/bin/env python3
"""Lista de fondos para el selector (Super + mantener N), en JSON.
Uso: fondos_lista.py <carpeta fondos> <carpeta miniaturas> <fondo actual>
Salida: {"actual": índice, "fondos": [{"o": original, "g": copia a tamaño de pantalla (si la hay), "c": categoría, "n": nombre, "m": miniatura, "v": vídeo, "f": favorito, "t": fecha (para «más nuevos»)}]}
Los fondos ocultos (~/.config/irokai/fondos-ocultos) no salen; los favoritos (fondos-favoritos) llevan "f": true.
Los vídeos y GIF (fondos animados) usan como miniatura su fotograma de ~/.local/state/irokai/fotogramas."""
import json
import os
import re
import sys

orig, mini, actual = sys.argv[1], sys.argv[2], (sys.argv[3] if len(sys.argv) > 3 else "")
EXT = (".jpg", ".jpeg", ".png", ".webp")
VID = (".mp4", ".webm", ".mkv", ".mov", ".gif")
FOTOGRAMAS = os.path.expanduser("~/.local/state/irokai/fotogramas")
try:   # color dominante de cada fondo (colores_fondos.py): para el filtro por color del selector
    COLORES = json.load(open(os.path.expanduser("~/.cache/irokai/colores.json")))
    if not isinstance(COLORES, dict): COLORES = {}
except Exception:
    COLORES = {}
# copias a tamaño de pantalla (pantalla.py, misma ruta relativa): la tarjeta central del carrusel las usa en vez del
# original (un PNG de 4K se decodifica entero, sin reducir al leer: ~0,5 s de CPU cada vez que pasaba al centro)
PANT = os.path.join(os.path.dirname(os.path.normpath(mini)), "pantalla")
CFG = os.path.join(os.environ.get("XDG_CONFIG_HOME", os.path.expanduser("~/.config")), "irokai")


def rutas(nombre):
    # errors="replace": con el archivo dañado (bytes que no son UTF-8) la lista entera se caía y el selector salía vacío
    try: return {l.rstrip("\n") for l in open(os.path.join(CFG, nombre), encoding="utf-8", errors="replace") if l.strip()}
    except OSError: return set()


OCULTOS, FAVORITOS = rutas("fondos-ocultos"), rutas("fondos-favoritos")
lista = []
for d, ds, fs in os.walk(orig):
    ds[:] = [x for x in ds if not x.startswith(".")]   # carpetas ocultas (p. ej. .originales-4k)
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
            m = os.path.join(FOTOGRAMAS, os.path.splitext(f)[0] + ".png")
        else:
            m = os.path.join(mini, os.path.splitext(rel)[0] + ".jpg")
        nombre = os.path.splitext(f)[0].replace("_", " ").replace("-", " ").strip() or f
        if video:
            nombre = re.sub(r"\s*(moewalls com|live wallpaper|wallpaper)\b", "", nombre).strip()
        try:
            mt = int(os.path.getmtime(p))
            if os.path.getsize(p) == 0: continue   # vacío (descarga a medias): no es una imagen (auditoría de robustez)
        except OSError: continue   # enlace roto o archivo que desaparece mientras se lista: se salta (antes tumbaba la lista entera)
        g = "" if video else os.path.join(PANT, rel)
        col = COLORES.get(p) if isinstance(COLORES.get(p), dict) else {}
        lista.append({"o": p, "g": g if g and os.path.exists(g) else "", "c": cat, "n": nombre[:60], "m": m if os.path.exists(m) else "", "v": video, "k": col.get("c", ""), "f": p in FAVORITOS, "p": col.get("p", []),
                      "t": mt})
lista.sort(key=lambda x: (x["c"], x["n"].lower()))
idx = next((i for i, x in enumerate(lista) if x["o"] == actual), 0)
print(json.dumps({"actual": idx, "fondos": lista}, ensure_ascii=False))
