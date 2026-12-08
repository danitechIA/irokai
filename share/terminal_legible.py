#!/usr/bin/env python3
"""Terminal legible con cualquier fondo: en el tema de kitty, los colores ANSI (rojo, verde, amarillo, azul, magenta,
cian) tienen que seguir pareciendo lo que son y leerse sobre el fondo. Con fondos en blanco y negro, Material 3 los
deja grises (el «verde» de git diff salía blanco y el «rojo», rosa claro: no se distinguían).
Un color que ya tiene su tono y color suficiente se deja tal cual; si no, se pone ese tono con algo del matiz del
tema. Después se sube su luz hasta un contraste de 4,5:1 con el fondo (WCAG AA).
En un tema claro, el negro (color0) y el gris (color8) se oscurecen igual: salían casi del color del fondo.
Uso: terminal_legible.py <tema de kitty>   (lo reescribe solo si cambia algo)"""
import colorsys, os, re, sys

# colorN → (tono en grados, luz normal / brillante)
TONOS = {1: 0, 2: 125, 3: 48, 4: 215, 5: 300, 6: 185}
MARGEN = 40        # grados de diferencia permitidos con el tono que toca
SAT_MIN = 0.28     # por debajo, es un gris: no vale como color


def hexa(r, g, b): return "#%02x%02x%02x" % tuple(round(max(0, min(1, x)) * 255) for x in (r, g, b))
def rgb(h): return tuple(int(h[i:i + 2], 16) / 255 for i in (1, 3, 5))


def lum(h):
    v = [x / 12.92 if x <= 0.03928 else ((x + 0.055) / 1.055) ** 2.4 for x in rgb(h)]
    return 0.2126 * v[0] + 0.7152 * v[1] + 0.0722 * v[2]


def contraste(a, b):
    a, b = lum(a), lum(b)
    return (max(a, b) + 0.05) / (min(a, b) + 0.05)


def arreglar(h, tono, brillante, fondo):
    hh, l, s = colorsys.rgb_to_hls(*rgb(h))
    dif = abs((hh * 360 - tono + 180) % 360 - 180)
    if s < SAT_MIN or dif > MARGEN:
        hh, s, l = tono / 360, 0.62, (0.74 if brillante else 0.66)
    # tema «claro» = el negro contrasta más que el blanco (cruce en luminancia ~0,18, no 0,4: con grises medios
    # aclarar hasta el blanco no llegaba nunca a 4,5:1 y el texto quedaba casi ilegible)
    claro = contraste("#000000", fondo) > contraste("#ffffff", fondo)
    nuevo = hexa(*colorsys.hls_to_rgb(hh, l, s))
    for _ in range(40):
        if contraste(nuevo, fondo) >= 4.5: break
        l = l - 0.02 if claro else l + 0.02
        nuevo = hexa(*colorsys.hls_to_rgb(hh, max(0, min(1, l)), s))
    return nuevo


def oscurecer(h, fondo, minimo):
    """Negro y gris en un tema claro: oscurece hasta el contraste mínimo (salían casi del color del fondo)."""
    hh, l, s = colorsys.rgb_to_hls(*rgb(h))
    nuevo = h
    for _ in range(60):
        if contraste(nuevo, fondo) >= minimo: break
        l = max(0, l - 0.02); nuevo = hexa(*colorsys.hls_to_rgb(hh, l, s))
    return nuevo


def main(p):
    s = open(p, encoding="utf-8").read()
    m = re.search(r"(?m)^background\s+(#[0-9a-fA-F]{6})", s)
    if not m: return
    fondo = m.group(1)

    claro = contraste("#000000", fondo) > contraste("#ffffff", fondo)
    def color(x):
        n = int(x.group(1))
        if n % 8 in TONOS: return arreglar(x.group(3), TONOS[n % 8], n >= 8, fondo)
        if claro and n in (0, 8): return oscurecer(x.group(3), fondo, 4.5 if n == 0 else 3.0)   # negro / gris
        return x.group(3)
    nuevo = re.sub(r"(?m)^color(\d+)(\s+)(#[0-9a-fA-F]{6})", lambda x: f"color{x.group(1)}{x.group(2)}" + color(x), s)
    if nuevo != s:
        t = p + ".tmp"; open(t, "w", encoding="utf-8").write(nuevo); os.replace(t, p)


if __name__ == "__main__":
    if len(sys.argv) != 2: sys.exit(__doc__)
    main(sys.argv[1])
