#!/usr/bin/env python3
"""Dominant colour of each wallpaper, for the picker's colour filter (Super + hold N), and its palette
("p": up to 5 colours, the heaviest ones) to preview in the picker before applying it.
Usage: fondos_lista.py … | colores_fondos.py -     → updates ~/.cache/irokai/colores.json
Only new or changed wallpapers are computed. A single ImageMagick process for every thumbnail
(raw 32×18 px): a few milliseconds per wallpaper. Runs at low priority."""
import colorsys, json, os, subprocess, sys

CACHE = os.path.expanduser("~/.cache/irokai/colores.json")
W, H = 32, 18
# hue (degrees) of each colour, in the order the picker shows them
TONOS = [("rojo", 345, 15), ("naranja", 15, 40), ("amarillo", 40, 70), ("verde", 70, 160), ("cian", 160, 200),
         ("azul", 200, 255), ("morado", 255, 290), ("rosa", 290, 345)]

def clasificar(px):
    peso = {n: 0.0 for n, _, _ in TONOS}; oscuro = claro = 0.0
    for i in range(0, len(px), 3):
        r, g, b = px[i] / 255, px[i + 1] / 255, px[i + 2] / 255
        h, s, v = colorsys.rgb_to_hsv(r, g, b)
        if v < 0.14: oscuro += 1; continue
        if s < 0.18: claro += v; oscuro += 1 - v; continue
        grado = h * 360
        for n, a, z in TONOS:
            if (a <= grado < z) if a < z else (grado >= a or grado < z):
                peso[n] += s * v * 2.2   # vivid colours win over greys even when they cover less
                break
    total = W * H
    mejor = max(peso, key=peso.get)
    if peso[mejor] < total * 0.12:             # almost no colour: dark or light
        return "claro" if claro > oscuro else "oscuro"
    return mejor

def paleta(px, n=5):
    """The n heaviest colours: the average of each group (hue in 12 sectors × light/dark, with greys apart)."""
    grupos = {}
    for i in range(0, len(px), 3):
        r, g, b = px[i], px[i + 1], px[i + 2]
        h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
        k = ("gris", int(v * 3)) if s < 0.18 or v < 0.14 else (int(h * 12) % 12, int(v * 2))
        x = grupos.setdefault(k, [0, 0, 0, 0.0])
        peso = 1 + s * v * 2   # as in clasificar: vivid colours count more
        x[0] += r * peso; x[1] += g * peso; x[2] += b * peso; x[3] += peso
    mejores = sorted(grupos.values(), key=lambda x: -x[3])[:n]
    return ["#%02x%02x%02x" % tuple(round(c / x[3]) for c in x[:3]) for x in mejores]


d = json.load(sys.stdin if sys.argv[1] == "-" else open(sys.argv[1]))
try: cache = json.load(open(CACHE))
except Exception: cache = {}
pend = []
for f in d.get("fondos", []):
    src = f.get("m") or f.get("o")
    if not src or not os.path.exists(src): continue
    clave = f["o"]; mt = int(os.path.getmtime(src))
    if cache.get(clave, {}).get("t") != mt or "p" not in cache.get(clave, {}):
        pend.append((clave, src, mt))
for i in range(0, len(pend), 64):
    lote = pend[i:i + 64]
    r = subprocess.run(["magick", *[s + "[0]" for _, s, _ in lote], "-resize", f"{W}x{H}!", "-depth", "8", "rgb:-"],
                       capture_output=True)
    datos = r.stdout; n = W * H * 3
    if len(datos) != n * len(lote):            # one image failed: one by one, so it doesn't leave the other 63 without colour
        datos, buenos = b"", []
        for x in lote:
            px = subprocess.run(["magick", x[1] + "[0]", "-resize", f"{W}x{H}!", "-depth", "8", "rgb:-"], capture_output=True).stdout
            if len(px) == n: datos += px; buenos.append(x)
            else: cache[x[0]] = {"t": x[2], "c": "", "p": []}   # unreadable: not tried again until the file changes
        lote = buenos
    for k, (clave, _, mt) in enumerate(lote):
        px = datos[k * n:(k + 1) * n]
        cache[clave] = {"t": mt, "c": clasificar(px), "p": paleta(px)}
vivos = {f["o"] for f in d.get("fondos", [])}
cache = {k: v for k, v in cache.items() if k in vivos}
os.makedirs(os.path.dirname(CACHE), exist_ok=True)
t = CACHE + ".tmp"; json.dump(cache, open(t, "w")); os.replace(t, CACHE)
print(len(pend), "calculados")
