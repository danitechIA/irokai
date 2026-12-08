#!/usr/bin/env python3
"""Tarjetas inclinadas del selector de fondos (Super + mantener N), generadas por adelantado.
Uso: fondos_lista.py … | tarjetas.py -  (o un archivo .json)  → crea las que falten en ~/.cache/irokai/tarjetas.
Se lanza con baja prioridad (nice/ionice) la primera vez que se abre el selector; cada tarjeta ~0,05 s."""
import json, math, os, subprocess, sys

INCL = 14
TAM = {"c": (560, 320), "l": (150, 300), "ll": (104, 260), "h": (150, 130)}
BASE = os.path.expanduser("~/.cache/irokai/tarjetas")

def ruta(f, tipo):
    clave = (f.get("m") or f.get("o")).replace("/", "_").replace(" ", "_")
    return os.path.join(BASE, tipo, os.path.splitext(clave)[0] + ".png")

def hacer(f, tipo):
    r = ruta(f, tipo)
    if os.path.exists(r):
        return
    w, h = TAM[tipo]
    if f.get("v") and not f.get("m"):      # fondo animado sin fotograma todavía: se saca uno del vídeo
        fr = os.path.expanduser("~/.local/state/irokai/fotogramas/" + os.path.splitext(os.path.basename(f["o"]))[0] + ".png")
        os.makedirs(os.path.dirname(fr), exist_ok=True)
        subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-ss", "1", "-i", f["o"], "-frames:v", "1", fr], capture_output=True)
        f["m"] = fr if os.path.exists(fr) else ""
    src = f.get("o") + "[0]" if tipo == "c" and not f.get("v") and f.get("o") and os.path.exists(f["o"]) else f.get("m")
    if not src:
        return
    os.makedirs(os.path.dirname(r), exist_ok=True)
    tmp = r + ".tmp.png"
    if tipo == "h":   # hexágono (vista «panal» del selector)
        poligono = f"polygon {w//4},0 {w-w//4},0 {w-1},{h//2} {w-w//4},{h-1} {w//4},{h-1} 0,{h//2}"
        forma = ["-alpha", "set", "(", "+clone", "-alpha", "transparent", "-fill", "white", "-draw", poligono, ")",
                 "-compose", "DstIn", "-composite"]
    else:
        forma = ["-alpha", "set", "-background", "none", "-shear", f"-{INCL}x0"]
    ok = subprocess.run(["magick", "-define", f"jpeg:size={w*2}x{h*2}", src, "-resize", f"{w}x{h}^", "-gravity", "center",
                         "-extent", f"{w}x{h}", *forma, "-strip", tmp], capture_output=True).returncode == 0
    if ok:
        os.replace(tmp, r)

d = json.load(sys.stdin if sys.argv[1] == "-" else open(sys.argv[1]))
for f in d.get("fondos", []):
    for tipo in ("l", "ll", "h", "c"):
        try:
            hacer(f, tipo)
        except Exception:
            pass
