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
}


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
    return completar(p, "dark")


if __name__ == "__main__":
    aqui = os.path.dirname(os.path.abspath(__file__))
    for nombre, t in TEMAS.items():
        with open(os.path.join(aqui, nombre + ".json"), "w") as f:
            json.dump({"dark": paleta(t)}, f, indent=1)
    print("temas:", ", ".join(TEMAS))
