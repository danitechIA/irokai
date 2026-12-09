#!/usr/bin/env python3
"""A readable terminal on any wallpaper: in the kitty theme, the ANSI colours (red, green, yellow, blue, magenta,
cyan) must still look like what they are and read on the background. With black-and-white wallpapers Material 3
turns them grey (git diff's "green" came out white and its "red" light pink: impossible to tell apart).
A colour that already has its hue and enough chroma is kept; otherwise it gets that hue with a bit of the theme's
tint. Then its lightness is raised to a 4.5:1 contrast with the background (WCAG AA).
In a light theme, black (color0) and grey (color8) are darkened the same way: they came out almost the background colour.
Usage: terminal_legible.py <kitty theme>   (only rewritten if something changes)"""
import colorsys, os, re, sys

# colorN → (hue in degrees, normal / bright lightness)
TONOS = {1: 0, 2: 125, 3: 48, 4: 215, 5: 300, 6: 185}
MARGEN = 40        # allowed difference in degrees from the expected hue
SAT_MIN = 0.28     # below this it's a grey and doesn't count as a colour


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
    # "light" theme = black contrasts more than white (crossover at luminance ~0.18, not 0.4: with mid greys,
    # lightening all the way to white never reached 4.5:1 and the text was barely readable)
    claro = contraste("#000000", fondo) > contraste("#ffffff", fondo)
    nuevo = hexa(*colorsys.hls_to_rgb(hh, l, s))
    for _ in range(40):
        if contraste(nuevo, fondo) >= 4.5: break
        l = l - 0.02 if claro else l + 0.02
        nuevo = hexa(*colorsys.hls_to_rgb(hh, max(0, min(1, l)), s))
    return nuevo


def oscurecer(h, fondo, minimo):
    """Black and grey in a light theme: darken to the minimum contrast (they came out almost the background colour)."""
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
        if claro and n in (0, 8): return oscurecer(x.group(3), fondo, 4.5 if n == 0 else 3.0)   # black / grey
        return x.group(3)
    nuevo = re.sub(r"(?m)^color(\d+)(\s+)(#[0-9a-fA-F]{6})", lambda x: f"color{x.group(1)}{x.group(2)}" + color(x), s)
    if nuevo != s:
        t = p + ".tmp"; open(t, "w", encoding="utf-8").write(nuevo); os.replace(t, p)


if __name__ == "__main__":
    if len(sys.argv) != 2: sys.exit(__doc__)
    main(sys.argv[1])
