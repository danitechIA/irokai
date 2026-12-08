#!/usr/bin/env python3
"""Paleta Material You de una imagen, en el formato plano que usa Irokai (claves como primary, surface_container…).

Uso: paleta_m3.py <imagen> [--scheme vibrant] [--dark|--light] -o <salida.json>

Orden de motores:
  1. matugen (dependencia de Irokai 3.0, repos oficiales): Material You real.
  2. noctalia theme (equipos con Noctalia).
  3. Respaldo propio (sin programas extra): color dominante con ImageMagick y tonos HSL.
El resultado es siempre el mismo diccionario plano {clave: "#rrggbb"}, que leen el shell (Paleta.qml)
y rapido.py para las plantillas de las apps.
"""
import argparse
import colorsys
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile

ESQUEMAS_MATUGEN = {  # nombres de Irokai/Noctalia → matugen
    "vibrant": "scheme-vibrant", "tonal-spot": "scheme-tonal-spot", "m3-tonal-spot": "scheme-tonal-spot",
    "expressive": "scheme-expressive", "fidelity": "scheme-fidelity", "content": "scheme-content",
    "neutral": "scheme-neutral", "monochrome": "scheme-monochrome", "rainbow": "scheme-rainbow", "fruit-salad": "scheme-fruit-salad",
}


def es_hex(v):
    return isinstance(v, str) and re.fullmatch(r"#?[0-9a-fA-F]{6}([0-9a-fA-F]{2})?", v) is not None


def hexa(v):
    v = v if v.startswith("#") else "#" + v
    return v[:7].lower()


def normalizar_matugen(datos, modo):
    """matugen ha cambiado de formato entre versiones; se aceptan todos:
    {"colors": {"dark": {k: hex}}}  ·  {"colors": {k: {"dark": hex}}}  ·  {"colors": {k: {"dark": {"color": hex}}}}"""
    c = datos.get("colors", datos)
    plano = {}
    if isinstance(c.get(modo), dict) and all(es_hex(v) for v in c[modo].values() if not isinstance(v, dict)):
        plano = {k: hexa(v) for k, v in c[modo].items() if es_hex(v)}
    else:
        for k, v in c.items():
            if not isinstance(v, dict):
                continue
            x = v.get(modo, v.get("default"))
            if isinstance(x, dict):
                x = x.get("color", x.get("hex"))
            if es_hex(x):
                plano[k] = hexa(x)
    return plano


def con_matugen(img, esquema, modo):
    out = subprocess.run(["matugen", "image", img, "--json", "hex", "--dry-run", "-t", ESQUEMAS_MATUGEN.get(esquema, "scheme-tonal-spot"), "-m", modo],
                         capture_output=True, text=True, timeout=30)
    if out.returncode != 0:
        return None
    try:
        return normalizar_matugen(json.loads(out.stdout), modo) or None
    except (ValueError, AttributeError):
        return None


def con_noctalia(img, esquema, modo):
    with tempfile.NamedTemporaryFile(suffix=".json", delete=False) as t:
        ruta = t.name
    try:
        r = subprocess.run(["noctalia", "theme", img, "--scheme", esquema, "--" + modo, "-o", ruta], capture_output=True, timeout=30)
        if r.returncode != 0:
            return None
        d = json.load(open(ruta))
        return d.get(modo, d)
    except (OSError, ValueError):
        return None
    finally:
        os.unlink(ruta)


# ── Respaldo propio ──
def dominante(img):
    """El color más presente que no sea casi gris ni casi negro/blanco (si no hay, el más presente)."""
    out = subprocess.run(["magick", img + "[0]", "-resize", "160x160", "+dither", "-colors", "10", "-format", "%c", "histogram:info:-"],
                         capture_output=True, text=True, timeout=30).stdout
    cols = []
    for linea in out.splitlines():
        m = re.search(r"(\d+):.*#([0-9A-Fa-f]{6})", linea)
        if m:
            h = m.group(2)
            rgb = tuple(int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))
            hh, ll, ss = colorsys.rgb_to_hls(*rgb)
            peso = int(m.group(1)) * (0.15 + ss) * (1 if 0.12 < ll < 0.88 else 0.2)
            cols.append((peso, hh, ss))
    if not cols:
        return 0.95, 0.6
    cols.sort(reverse=True)
    return cols[0][1], cols[0][2]


def tono(h, s, t):
    """«Tono» al estilo Material: t = luminosidad 0-100 con la misma tonalidad."""
    r, g, b = colorsys.hls_to_rgb(h % 1, t / 100, s)
    return "#%02x%02x%02x" % (round(r * 255), round(g * 255), round(b * 255))


def respaldo(img, esquema, modo):
    h, s = dominante(img)
    s = max(0.6, min(0.95, s * (1.4 if esquema == "vibrant" else 1.1)))
    h2, h3 = h + 0.08, h - 0.18          # secundario y terciario: tonalidades vecinas
    oscuro = modo == "dark"
    T = (lambda o, c: o if oscuro else c)
    n, sn = h, 0.12                       # neutros con un toque del tono
    p = {
        "source_color": tono(h, s, 50),
        "primary": tono(h, s, T(66, 40)), "on_primary": tono(h, s, T(12, 100)),
        "primary_container": tono(h, s, T(30, 90)), "on_primary_container": tono(h, s, T(90, 10)),
        "secondary": tono(h2, s * 0.75, T(64, 40)), "on_secondary": tono(h2, s * 0.75, T(12, 100)),
        "secondary_container": tono(h2, s * 0.6, T(30, 90)), "on_secondary_container": tono(h2, s * 0.6, T(90, 10)),
        "tertiary": tono(h3, s * 0.85, T(66, 40)), "on_tertiary": tono(h3, s * 0.85, T(12, 100)),
        "tertiary_container": tono(h3, s * 0.7, T(30, 90)), "on_tertiary_container": tono(h3, s * 0.7, T(90, 10)),
        "error": T("#ffb4ab", "#ba1a1a"), "on_error": T("#690005", "#ffffff"),
        "error_container": T("#93000a", "#ffdad6"), "on_error_container": T("#ffdad6", "#410002"),
        "surface": tono(n, sn * 3, T(9, 98)), "on_surface": tono(n, sn, T(90, 10)),
        "surface_variant": tono(n, sn * 1.5, T(30, 90)), "on_surface_variant": tono(n, sn * 1.5, T(80, 30)),
        "surface_container_lowest": tono(n, sn, T(4, 100)), "surface_container_low": tono(n, sn, T(10, 96)),
        "surface_container": tono(n, sn * 3, T(16, 94)), "surface_container_high": tono(n, sn * 3, T(19, 92)),
        "surface_container_highest": tono(n, sn, T(22, 90)), "surface_dim": tono(n, sn, T(6, 87)), "surface_bright": tono(n, sn, T(24, 98)),
        "outline": tono(n, sn * 1.5, T(60, 50)), "outline_variant": tono(n, sn * 1.5, T(30, 80)),
        "inverse_surface": tono(n, sn, T(90, 20)), "inverse_on_surface": tono(n, sn, T(20, 95)), "inverse_primary": tono(h, s, T(40, 80)),
        "shadow": "#000000", "scrim": "#000000", "surface_tint": tono(h, s, T(78, 40)),
        "background": tono(n, sn, T(6, 98)), "on_background": tono(n, sn, T(90, 10)),
    }
    for k in ("primary", "secondary", "tertiary"):
        p[k + "_fixed"] = p[k + "_container"] if not oscuro else tono(h if k == "primary" else h2 if k == "secondary" else h3, s * 0.7, 90)
        p[k + "_fixed_dim"] = tono(h if k == "primary" else h2 if k == "secondary" else h3, s * 0.7, 80)
        p["on_" + k + "_fixed"] = tono(h, s * 0.7, 10)
        p["on_" + k + "_fixed_variant"] = tono(h, s * 0.7, 30)
    return p


def completar(p, modo):
    """Claves que añade Noctalia y no da matugen ni el respaldo: hover y colores de la terminal (ANSI legibles)."""
    oscuro = modo == "dark"
    p.setdefault("hover", p.get("surface_container_high", p["surface"]))
    p.setdefault("on_hover", p.get("on_surface"))
    base = {"black": 0.0, "red": 0.0, "green": 0.33, "yellow": 0.15, "blue": 0.6, "magenta": 0.83, "cyan": 0.5, "white": 0.0}
    for k, h in base.items():
        for brillo, luz in (("normal", 0.62 if oscuro else 0.42), ("bright", 0.74 if oscuro else 0.5)):
            if k == "black":
                v = p["surface_container_high"] if brillo == "normal" else p.get("outline", p["surface_container_highest"])
            elif k == "white":
                v = p["on_surface_variant"] if brillo == "normal" else p["on_surface"]
            else:
                r, g, b = colorsys.hls_to_rgb(h, luz, 0.65)
                v = "#%02x%02x%02x" % (round(r * 255), round(g * 255), round(b * 255))
            p.setdefault(f"terminal_{brillo}_{k}", v)
    p.setdefault("terminal_foreground", p["on_surface"]); p.setdefault("terminal_background", p["surface"])
    p.setdefault("terminal_cursor", p["primary"]); p.setdefault("terminal_cursor_text", p["on_primary"])
    p.setdefault("terminal_selection_fg", p["on_primary_container"]); p.setdefault("terminal_selection_bg", p["primary_container"])
    return p


def _lum(x):
    x = x.lstrip("#"); f = lambda c: c / 12.92 if c <= 0.03928 else ((c + 0.055) / 1.055) ** 2.4
    r, g, b = (f(int(x[i:i + 2], 16) / 255) for i in (0, 2, 4)); return 0.2126 * r + 0.7152 * g + 0.0722 * b


def _contraste(a, b):
    x, y = sorted((_lum(a), _lum(b)), reverse=True); return (x + 0.05) / (y + 0.05)


def legible(p, modo):
    """Acentos que se distinguen del fondo (3,5:1 sobre surface_container) y texto encima que se lee (4,5:1).
    Material deja en claro dorados y amarillos casi invisibles sobre crema (2,9:1 visto el 01/12/2026)."""
    claro = modo == "light"
    fondo = p.get("surface_container", p.get("surface"))
    if not (isinstance(fondo, str) and fondo.startswith("#")):
        return p
    for k in ("primary", "secondary", "tertiary"):
        c = p.get(k)
        if not (isinstance(c, str) and c.startswith("#") and len(c) == 7):
            continue
        h, l, s = colorsys.rgb_to_hls(*(int(c[i:i + 2], 16) / 255 for i in (1, 3, 5)))
        for _ in range(40):
            r, g, b = colorsys.hls_to_rgb(h, max(0, min(1, l)), s)
            c2 = "#%02x%02x%02x" % (round(r * 255), round(g * 255), round(b * 255))
            if _contraste(c2, fondo) >= 3.5 and max(_contraste(c2, "#f7f7f7"), _contraste(c2, "#1a1a1a")) >= 4.5:
                break
            l += -0.015 if claro else 0.015
        if c2 != c:
            p[k] = c2
            on = "on_" + k   # el texto de encima, el que más se lea
            if on in p:
                p[on] = "#ffffff" if _contraste("#ffffff", c2) >= _contraste("#111111", c2) else "#111111"
    return p


def generar(img, esquema="vibrant", modo="dark", motor=None):
    motores = [("matugen", con_matugen), ("noctalia", con_noctalia), ("respaldo", respaldo)]
    for nombre, f in motores:
        if motor and nombre != motor:
            continue
        if nombre != "respaldo" and not shutil.which(nombre):
            continue
        p = f(img, esquema, modo)
        if p and "primary" in p and "surface" in p:
            return nombre, completar(legible(p, modo), modo)
    return "respaldo", completar(legible(respaldo(img, esquema, modo), modo), modo)


def main():
    a = argparse.ArgumentParser()
    a.add_argument("imagen")
    a.add_argument("--scheme", default="vibrant")
    a.add_argument("--dark", action="store_true")
    a.add_argument("--light", action="store_true")
    a.add_argument("--motor", choices=["matugen", "noctalia", "respaldo"])
    a.add_argument("-o", "--salida", required=True)
    x = a.parse_args()
    modo = "light" if x.light else "dark"
    nombre, p = generar(x.imagen, x.scheme, modo, x.motor)
    tmp = x.salida + ".tmp"
    os.makedirs(os.path.dirname(os.path.abspath(x.salida)), exist_ok=True)
    with open(tmp, "w") as f:
        json.dump(p, f, indent=2)
    os.replace(tmp, x.salida)          # el shell vigila el archivo: nunca a medias
    print(nombre, file=sys.stderr)


if __name__ == "__main__":
    main()
