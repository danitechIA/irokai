#!/usr/bin/env python3
"""Irokai's "vivid" palette: the wallpaper palette, with more colour.
Usage: paleta_viva.py <palette.json> <output.json> [intensity=1.0] [--m3 <palette.json>] [--acento secondary|tertiary]
  intensity: 0 = the wallpaper's colours as they are; negative = more muted; 0.8 "viva"; 1.4 "intensa".
  --acento: that wallpaper colour becomes the main one (swaps places with primary).
  --propios "primary=#rrggbb surface=#rrggbb …": hand-picked colours (RGB), on top of the wallpaper's.
        Keys: primary secondary tertiary surface surface_variant on_surface on_surface_variant outline
  --m3: also rewrites that palette (Material 3 format) with the same vivid colours,
        so the terminal, VS Code and Discord (Irokai templates) match the interface.
Material 3 leaves surfaces almost grey and accents pastel. Here, with the same hues from the wallpaper:
more saturated accents (at a lightness that reads well on dark) and surfaces with more of the wallpaper's tint.
The output is a colour scheme in the community-palettes format."""
import colorsys, json, sys

src, dst = sys.argv[1], sys.argv[2]
args = [a for a in sys.argv[3:]]
m3 = args[args.index("--m3") + 1] if "--m3" in args else None
acento_elegido = args[args.index("--acento") + 1] if "--acento" in args else "primary"
import re as _re
PROPIOS = dict(x.split("=", 1) for x in (args[args.index("--propios") + 1].split() if "--propios" in args else [])
               if "=" in x and _re.fullmatch(r"#[0-9a-fA-F]{6}", x.split("=", 1)[1]))
k = next((float(a) for a in args if a.lstrip("-").replace(".", "", 1).isdigit()), 1.0)
d = json.load(open(src)); c = d.get("colors", d)

def get(clave, otro="#808080"):
    v = c.get(clave, otro)
    return v.get("dark", otro) if isinstance(v, dict) else v

def hls(h):
    h = h.lstrip("#"); return colorsys.rgb_to_hls(*(int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)))
def hexa(h, l, s):
    r, g, b = colorsys.hls_to_rgb(h, max(0, min(1, l)), max(0, min(1, s)))
    return "#%02x%02x%02x" % (round(r * 255), round(g * 255), round(b * 255))

# Light mode (light surface in the source palette): everything the other way round. With only a dark path, light
# mode got dark surfaces and accents so pale they couldn't be read on the background (contrast ~1.4).
CLARO = hls(get("surface", "#141414"))[1] > 0.5

def _lum(x):
    x = x.lstrip("#"); f = lambda c: c / 12.92 if c <= 0.03928 else ((c + 0.055) / 1.055) ** 2.4
    r, g, b = (f(int(x[i:i + 2], 16) / 255) for i in (0, 2, 4)); return 0.2126 * r + 0.7152 * g + 0.0722 * b
def contraste(a, b):
    x, y = sorted((_lum(a), _lum(b)), reverse=True); return (x + 0.05) / (y + 0.05)
FONDO = get("surface_container", get("surface", "#141414"))

def acento(clave):   # more saturated; a lightness that reads well on the surface (0.62-0.72 on dark, 0.30-0.40 on light)
    h, l, s = hls(get(clave))
    lo, hi = (0.30, 0.40) if CLARO else (0.62, 0.72)
    l, s = min(hi, max(lo, l)), min(1.0, s * (1 + 0.35 * k) + 0.08 * k)
    # and if it still blends into the background (yellows and golds on light, dark blues on dark), push it to 3.5:1
    for _ in range(30):
        c_ = hexa(h, l, s)   # (and the text on top, near white or near black, must read too: 4.5:1)
        if contraste(c_, FONDO) >= 3.5 and max(contraste(c_, "#f7f7f7"), contraste(c_, "#1a1a1a")) >= 4.5: break
        l += -0.02 if CLARO else 0.02
    return hexa(h, l, s)

def superficie(clave, tinte, luz=0.0):   # more of the wallpaper's tint (near black or near white hides the colour)
    h, l, s = hls(get(clave))
    if CLARO:
        return hexa(h, max(0.86, min(0.97, l * (1 - 0.3 * luz * k))), min(0.55, s * (1 + 0.45 * k) + tinte * k))
    return hexa(h, min(0.30, l * (1 + luz * k)), min(0.62, s * (1 + 0.45 * k) + tinte * k))

def sobre(color):   # text on an accent: near black or near white with a touch of its hue (whichever reads better)
    h, _, _ = hls(color); claro, oscuro_ = hexa(h, 0.97, 0.35), hexa(h, 0.10, 0.35)
    return claro if contraste(claro, color) >= contraste(oscuro_, color) else oscuro_

P, S, T = acento("primary"), acento("secondary"), acento("tertiary")
if acento_elegido == "secondary": P, S = S, P
elif acento_elegido == "tertiary": P, T = T, P
surf, surfv = superficie("surface", 0.06, 0.18), superficie("surface_variant", 0.08, 0.18)
P, S, T = PROPIOS.get("primary", P), PROPIOS.get("secondary", S), PROPIOS.get("tertiary", T)
surf, surfv = PROPIOS.get("surface", surf), PROPIOS.get("surface_variant", surfv)
oscuro = {
    "mPrimary": P, "mOnPrimary": sobre(P), "mSecondary": S, "mOnSecondary": sobre(S),
    "mTertiary": T, "mOnTertiary": sobre(T), "mError": get("error", "#fd4663"), "mOnError": get("on_error", "#1a1a1a"),
    "mSurface": surf, "mOnSurface": PROPIOS.get("on_surface", get("on_surface", "#ececec")), "mSurfaceVariant": surfv,
    "mOnSurfaceVariant": PROPIOS.get("on_surface_variant", get("on_surface_variant", "#cfcfcf")),
    "mOutline": PROPIOS.get("outline", get("outline", "#808080") if CLARO else superficie("outline", 0.05)),
    "mShadow": "#000000", "mHover": P, "mOnHover": sobre(P),
}
term = {"foreground": get("terminal_foreground", oscuro["mOnSurface"]), "background": get("terminal_background", surf),
        "selectionFg": get("terminal_selection_fg", sobre(P)), "selectionBg": get("terminal_selection_bg", P),
        "cursorText": get("terminal_cursor_text", surf), "cursor": get("terminal_cursor", P)}
for grupo, pref in (("normal", "terminal_normal_"), ("bright", "terminal_bright_")):
    term[grupo] = {n: get(pref + n, "#888888") for n in ("black", "red", "green", "yellow", "blue", "magenta", "cyan", "white")}
oscuro["terminal"] = term
json.dump({"dark": oscuro, "light": oscuro}, open(dst + ".tmp", "w"), indent=1)   # (the same: it already comes in the right mode)
import os; os.replace(dst + ".tmp", dst)

if m3:   # the same vivid palette in M3 format (keys primary, surface…), keeping the original structure
    cambios = {"primary": P, "on_primary": sobre(P), "secondary": S, "on_secondary": sobre(S), "tertiary": T,
               "on_tertiary": sobre(T), "surface": surf, "surface_variant": surfv, "surface_tint": P}
    cambios.update({c_: v_ for c_, v_ in PROPIOS.items() if c_ in ("on_surface", "on_surface_variant", "outline")})
    base = json.load(open(src)); col = base.get("colors", base)
    for clave, valor in cambios.items():
        if clave in col:
            if isinstance(col[clave], dict):
                for modo in col[clave]: col[clave][modo] = valor
            else:
                col[clave] = valor
    json.dump(base, open(m3 + ".tmp", "w")); os.replace(m3 + ".tmp", m3)
