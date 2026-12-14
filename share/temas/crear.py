#!/usr/bin/env python3
"""Genera las paletas de los temas clásicos (share/temas/<tema>.json, claves Material como el resto de Irokai).
Colores oficiales de cada tema (licencias MIT/permisivas; créditos en LEGAL.md). Ejecutar al cambiar algo aquí."""
import json, os, sys
sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
from paleta_m3 import completar

# base (fondo), manto (fondo más hondo), sup0/sup1/sup2 (capas), texto, sub (texto secundario), borde,
# acento, acento2, acento3, error, y colores ANSI (rojo, verde, amarillo, azul, magenta, cian)
TEMAS = {
    "catppuccin": dict(base="#1e1e2e", manto="#181825", sup0="#313244", sup1="#45475a", sup2="#585b70", texto="#cdd6f4", sub="#bac2de", borde="#6c7086",
                       a1="#cba6f7", a2="#f5c2e7", a3="#94e2d5", err="#f38ba8", ansi=("#f38ba8", "#a6e3a1", "#f9e2af", "#89b4fa", "#f5c2e7", "#94e2d5")),
    "dracula":    dict(base="#282a36", manto="#21222c", sup0="#343746", sup1="#44475a", sup2="#565970", texto="#f8f8f2", sub="#c0c2d0", borde="#6272a4",
                       a1="#bd93f9", a2="#ff79c6", a3="#50fa7b", err="#ff5555", ansi=("#ff5555", "#50fa7b", "#f1fa8c", "#bd93f9", "#ff79c6", "#8be9fd")),
    "gruvbox":    dict(base="#282828", manto="#1d2021", sup0="#32302f", sup1="#3c3836", sup2="#504945", texto="#ebdbb2", sub="#d5c4a1", borde="#665c54",
                       a1="#fe8019", a2="#fabd2f", a3="#8ec07c", err="#fb4934", ansi=("#fb4934", "#b8bb26", "#fabd2f", "#83a598", "#d3869b", "#8ec07c")),
    "kanagawa":   dict(base="#1f1f28", manto="#16161d", sup0="#2a2a37", sup1="#363646", sup2="#54546d", texto="#dcd7ba", sub="#c8c093", borde="#727169",
                       a1="#7e9cd8", a2="#957fb8", a3="#7aa89f", err="#e82424", ansi=("#c34043", "#76946a", "#c0a36e", "#7e9cd8", "#957fb8", "#6a9589")),
    "nord":       dict(base="#2e3440", manto="#262a33", sup0="#3b4252", sup1="#434c5e", sup2="#4c566a", texto="#eceff4", sub="#d8dee9", borde="#616e88",
                       a1="#88c0d0", a2="#81a1c1", a3="#a3be8c", err="#bf616a", ansi=("#bf616a", "#a3be8c", "#ebcb8b", "#81a1c1", "#b48ead", "#88c0d0")),
    "tokyo-night": dict(base="#1a1b26", manto="#16161e", sup0="#24283b", sup1="#292e42", sup2="#414868", texto="#c0caf5", sub="#a9b1d6", borde="#565f89",
                       a1="#7aa2f7", a2="#bb9af7", a3="#7dcfff", err="#f7768e", ansi=("#f7768e", "#9ece6a", "#e0af68", "#7aa2f7", "#bb9af7", "#7dcfff")),
    "ayu":        dict(base="#0b0e14", manto="#07090d", sup0="#11151c", sup1="#1a1f29", sup2="#2d3640", texto="#bfbdb6", sub="#acb6bf", borde="#565b66",
                       a1="#e6b450", a2="#ffb454", a3="#95e6cb", err="#d95757", ansi=("#f07178", "#aad94c", "#e6b450", "#59c2ff", "#d2a6ff", "#95e6cb")),
    "eldritch":   dict(base="#212337", manto="#171928", sup0="#292e42", sup1="#323449", sup2="#3b4261", texto="#ebfafa", sub="#b9c4d9", borde="#7081d0",
                       a1="#37f499", a2="#04d1f9", a3="#a48cf2", err="#f16c75", ansi=("#f16c75", "#37f499", "#f1fc79", "#a48cf2", "#f265b5", "#04d1f9")),
    "rose-pine":  dict(base="#191724", manto="#13111e", sup0="#1f1d2e", sup1="#26233a", sup2="#403d52", texto="#e0def4", sub="#908caa", borde="#6e6a86",
                       a1="#c4a7e7", a2="#ebbcba", a3="#9ccfd8", err="#eb6f92", ansi=("#eb6f92", "#31748f", "#f6c177", "#9ccfd8", "#c4a7e7", "#ebbcba")),
    "everforest": dict(base="#2d353b", manto="#232a2e", sup0="#343f44", sup1="#3d484d", sup2="#475258", texto="#d3c6aa", sub="#9da9a0", borde="#859289",
                       a1="#a7c080", a2="#83c092", a3="#dbbc7f", err="#e67e80", ansi=("#e67e80", "#a7c080", "#dbbc7f", "#7fbbb3", "#d699b6", "#83c092")),
    "one-dark":   dict(base="#282c34", manto="#21252b", sup0="#2c313a", sup1="#3e4451", sup2="#4b5263", texto="#abb2bf", sub="#9da5b4", borde="#5c6370",
                       a1="#61afef", a2="#c678dd", a3="#98c379", err="#e06c75", ansi=("#e06c75", "#98c379", "#e5c07b", "#61afef", "#c678dd", "#56b6c2")),
    # «Noctalia» (esquema de serie de 2.x): en Irokai 3 es la paleta propia de Irokai, rosa sobre noche
    "noctalia":   dict(base="#16131a", manto="#100e13", sup0="#211c26", sup1="#2b2531", sup2="#3a3242", texto="#ece0e6", sub="#b8a8b2", borde="#6d5f69",
                       a1="#f457ac", a2="#d6955c", a3="#8fd1c1", err="#ff6b6b", ansi=("#ff6b8b", "#9ce69c", "#f5d76e", "#7aa2f7", "#f457ac", "#7fdbca")),
    # Irokai's own palettes (original)
    "sakura":     dict(base="#1c1519", manto="#150f13", sup0="#271d23", sup1="#33262e", sup2="#47343f", texto="#f6e4ec", sub="#cdb2bf", borde="#7d6170",
                       a1="#ff8fb8", a2="#ffc2d6", a3="#9fd9c4", err="#ff6b81", ansi=("#ff6b81", "#9fd9a4", "#f7d58b", "#8fb8ff", "#ff8fb8", "#8fd9d9")),
    "bosque":     dict(base="#141a16", manto="#0e1310", sup0="#1c241f", sup1="#263029", sup2="#364338", texto="#e1eadf", sub="#aebcab", borde="#5f6f5f",
                       a1="#7fcf8a", a2="#c9d77a", a3="#e0a96d", err="#e5735f", ansi=("#e5735f", "#7fcf8a", "#d9c66b", "#79b4c9", "#c49ac9", "#7fc9b4")),
    "oceano":     dict(base="#0d1720", manto="#09111a", sup0="#13212d", sup1="#1b2d3c", sup2="#284155", texto="#dceaf5", sub="#9fb7c9", borde="#557086",
                       a1="#4fc3f7", a2="#80deea", a3="#ffd180", err="#ff7070", ansi=("#ff7070", "#7fe0a8", "#ffd180", "#4fc3f7", "#b39ddb", "#80deea")),
    "atardecer":  dict(base="#1d1418", manto="#160e12", sup0="#291b21", sup1="#36232b", sup2="#4b313c", texto="#fbe6dc", sub="#d4b2a6", borde="#85615a",
                       a1="#ff9e64", a2="#ff6f91", a3="#ffd166", err="#ff5c5c", ansi=("#ff5c5c", "#a8d989", "#ffd166", "#7aa7ff", "#ff6f91", "#7fd8d0")),
    "monocromo":  dict(base="#121212", manto="#0b0b0b", sup0="#1c1c1c", sup1="#262626", sup2="#383838", texto="#ededed", sub="#b0b0b0", borde="#5c5c5c",
                       a1="#e0e0e0", a2="#bdbdbd", a3="#9e9e9e", err="#ff6b6b", ansi=("#d97b7b", "#a8c9a0", "#d6c98f", "#93a9c9", "#b9a3c4", "#98c4c4")),
    "neon":       dict(base="#0c0b14", manto="#07060d", sup0="#15132a", sup1="#1f1b3a", sup2="#2e2954", texto="#eae6ff", sub="#b2aad8", borde="#5d5594",
                       a1="#ff2bd6", a2="#00f0ff", a3="#b6ff3b", err="#ff3b6b", ansi=("#ff3b6b", "#b6ff3b", "#ffe53b", "#3b9dff", "#ff2bd6", "#00f0ff")),
    "cafe":       dict(base="#1b1612", manto="#14100d", sup0="#251e18", sup1="#312820", sup2="#45382d", texto="#efe3d3", sub="#c7b39c", borde="#7a6652",
                       a1="#d8a16b", a2="#e8c79a", a3="#9fbf8f", err="#e07060", ansi=("#e07060", "#9fbf8f", "#e8c79a", "#8fa8c8", "#c79ab0", "#8fc4b8")),
    "lavanda":    dict(base="#17141f", manto="#110e18", sup0="#211c2c", sup1="#2b2539", sup2="#3d3450", texto="#ece6fa", sub="#bab0d4", borde="#6e6390",
                       a1="#b69cff", a2="#ffb3e6", a3="#9fe3d6", err="#ff7a9c", ansi=("#ff7a9c", "#9fe3b0", "#f5dc9a", "#9cb4ff", "#b69cff", "#9fe3d6")),
    "desierto":   dict(base="#1e1914", manto="#16120e", sup0="#2a231c", sup1="#372e25", sup2="#4c4034", texto="#f3e7d4", sub="#cdb998", borde="#86735a",
                       a1="#e9b872", a2="#d9825b", a3="#8fb3a8", err="#d9604a", ansi=("#d9604a", "#a9bf7a", "#e9b872", "#7f9fb3", "#c48a9a", "#8fb3a8")),
    "matrix":     dict(base="#050a06", manto="#020503", sup0="#0b150d", sup1="#112014", sup2="#1b331f", texto="#c8ffd2", sub="#7fd18f", borde="#2f6b3a",
                       a1="#39ff6a", a2="#9dff7a", a3="#00d9a3", err="#ff5f5f", ansi=("#ff5f5f", "#39ff6a", "#d9ff5f", "#3fbf9f", "#7fd9a3", "#00d9a3")),
}
NOMBRES = {"sakura": "Sakura", "bosque": "Bosque", "oceano": "Océano", "atardecer": "Atardecer", "monocromo": "Monocromo", "neon": "Neón",
           "cafe": "Café", "lavanda": "Lavanda", "desierto": "Desierto", "matrix": "Matrix", "tokyo-night": "Tokyo Night", "one-dark": "One Dark",
           "rose-pine": "Rosé Pine"}


def _hsl(h):
    import colorsys
    h = h.lstrip("#"); r, g, b = (int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))
    hh, l, ss = colorsys.rgb_to_hls(r, g, b); return hh, ss, l


def _hex(hh, ss, l):
    import colorsys
    r, g, b = colorsys.hls_to_rgb(hh % 1, max(0, min(1, l)), max(0, min(1, ss)))
    return "#%02x%02x%02x" % (round(r * 255), round(g * 255), round(b * 255))


def desde_colores(a1, a2=None, a3=None, claro=False):
    """A whole palette from 1-3 colours: surfaces tinted with the first one's hue, text and terminal colours readable."""
    h, s, _ = _hsl(a1)
    a2 = a2 or _hex(h + 0.08, min(1, s), 0.75)
    a3 = a3 or _hex(h + 0.45, min(0.6, s), 0.72)
    ts = min(0.25, s * 0.35)
    if claro:
        sup = [_hex(h, ts, l) for l in (0.97, 0.99, 0.93, 0.89, 0.83)]
        texto, sub, borde = _hex(h, 0.15, 0.13), _hex(h, 0.1, 0.32), _hex(h, 0.08, 0.6)
        a1 = _hex(h, s, min(0.45, _hsl(a1)[2]))
    else:
        sup = [_hex(h, ts, l) for l in (0.09, 0.06, 0.13, 0.17, 0.24)]
        texto, sub, borde = _hex(h, 0.2, 0.92), _hex(h, 0.12, 0.74), _hex(h, 0.1, 0.42)
    ansi = tuple(_hex(x, 0.65, 0.45 if claro else 0.68) for x in (0.0, 0.33, 0.14, 0.6, 0.85, 0.5))
    return dict(base=sup[0], manto=sup[1], sup0=sup[2], sup1=sup[3], sup2=sup[4], texto=texto, sub=sub, borde=borde,
                a1=a1, a2=a2, a3=a3, err=_hex(0.0, 0.75, 0.42 if claro else 0.65), ansi=ansi)


def paleta(t):
    p = {
        "source_color": t["a1"], "primary": t["a1"], "on_primary": t["manto"], "primary_container": t["sup1"], "on_primary_container": t["a1"],
        "secondary": t["a2"], "on_secondary": t["manto"], "secondary_container": t["sup1"], "on_secondary_container": t["a2"],
        "tertiary": t["a3"], "on_tertiary": t["manto"], "tertiary_container": t["sup1"], "on_tertiary_container": t["a3"],
        "error": t["err"], "on_error": t["manto"], "error_container": t["sup1"], "on_error_container": t["err"],
        "surface": t["base"], "on_surface": t["texto"], "surface_variant": t["sup1"], "on_surface_variant": t["sub"],
        "surface_container_lowest": t["manto"], "surface_container_low": t["manto"], "surface_container": t["sup0"],
        "surface_container_high": t["sup1"], "surface_container_highest": t["sup2"], "surface_dim": t["manto"], "surface_bright": t["sup2"],
        "outline": t["borde"], "outline_variant": t["sup2"], "inverse_surface": t["texto"], "inverse_on_surface": t["base"], "inverse_primary": t["sup1"],
        "shadow": "#000000", "scrim": "#000000", "surface_tint": t["a1"], "background": t["base"], "on_background": t["texto"],
    }
    for k in ("primary", "secondary", "tertiary"):
        p[k + "_fixed"] = p[k]; p[k + "_fixed_dim"] = p[k]; p["on_" + k + "_fixed"] = t["manto"]; p["on_" + k + "_fixed_variant"] = t["sup1"]
    for nombre, c in zip(("red", "green", "yellow", "blue", "magenta", "cyan"), t["ansi"]):
        p["terminal_normal_" + nombre] = c; p["terminal_bright_" + nombre] = c
    return completar(p, t.get("modo", "dark"))


if __name__ == "__main__" and len(sys.argv) > 1 and sys.argv[1] == "propia":
    # crear.py propia <out.json> <name> <#hex> [#hex] [#hex] [--claro]: a palette of your own from 1-3 colours
    args = [a for a in sys.argv[2:] if a != "--claro"]; claro = "--claro" in sys.argv
    out, nombre, cols = args[0], args[1], [("#" + c.lstrip("#")).lower() for c in args[2:5]]
    t = desde_colores(*cols, claro=claro); t["modo"] = "light" if claro else "dark"
    d = {"nombre": nombre, "dark": paleta(t)}
    if claro: d["light"] = d["dark"]
    tmp = out + ".tmp"; json.dump(d, open(tmp, "w"), indent=1); os.replace(tmp, out); sys.exit(0)
if __name__ == "__main__":
    aqui = os.path.dirname(os.path.abspath(__file__))
    for nombre, t in TEMAS.items():
        with open(os.path.join(aqui, nombre + ".json"), "w") as f:
            json.dump({"nombre": NOMBRES.get(nombre, nombre.replace("-", " ").title()), "dark": paleta(t)}, f, indent=1)
    print("temas:", ", ".join(TEMAS))
