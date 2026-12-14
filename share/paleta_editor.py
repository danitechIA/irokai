#!/usr/bin/env python3
"""Irokai palette editor: build a palette from scratch colour by colour, export and import it to share.

A draft keeps the editable "roles" (the same ones as share/temas/crear.py) and becomes a full Material palette
(every key the desktop, terminal and apps read) through crear.paleta().
  paleta_editor.py empezar <draft> <source.json|vacia>      roles taken from an existing palette (or a neutral start)
  paleta_editor.py poner <draft> <role> <#rrggbb>
  paleta_editor.py ver <draft>                              JSON for the Centre: roles with names and values
  paleta_editor.py construir <draft> <out.json> <name>      the full palette
  paleta_editor.py exportar <palette.json> <out> <name>     shareable file (only colours, nothing executable)
  paleta_editor.py importar <file> <dir>                    → prints the new id
  paleta_editor.py muestras <palette.json>                  8 colours for the gallery cards
  paleta_editor.py generar <draft> [seed]                   "surprise me": a random harmonious palette (keeps light/dark)
  paleta_editor.py retocar <draft> <how>                    vivo|suave|calido|frio|claro|oscuro|contraste
  paleta_editor.py lado <palette.json> <dark|light> <out>  that side (made from the other if missing)
  paleta_editor.py contraste <draft>                        JSON: text/accent readability (WCAG ratios)"""
import json, os, re, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "temas"))
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from crear import paleta as construir_paleta, desde_colores, _hsl, _hex  # noqa: E402
import random  # noqa: E402

HEX = re.compile(r"^#[0-9a-fA-F]{6}$")
# role, name shown in the Centre, group
ROLES = [("base", "Fondo de paneles", "Fondos"), ("manto", "Fondo más hondo", "Fondos"), ("sup0", "Tarjetas", "Fondos"),
         ("sup1", "Tarjetas resaltadas", "Fondos"), ("sup2", "Capa más alta", "Fondos"),
         ("texto", "Texto", "Texto"), ("sub", "Texto suave", "Texto"), ("borde", "Bordes", "Texto"),
         ("a1", "Color principal", "Acentos"), ("a2", "Secundario", "Acentos"), ("a3", "Terciario", "Acentos"), ("err", "Error y avisos", "Acentos"),
         ("t0", "Terminal: rojo", "Terminal"), ("t1", "Terminal: verde", "Terminal"), ("t2", "Terminal: amarillo", "Terminal"),
         ("t3", "Terminal: azul", "Terminal"), ("t4", "Terminal: magenta", "Terminal"), ("t5", "Terminal: cian", "Terminal")]
CLAVES = [r[0] for r in ROLES]
ANSI = ("red", "green", "yellow", "blue", "magenta", "cyan")


def lado(d):
    if isinstance(d, dict) and isinstance(d.get("dark"), dict): return d["dark"]
    return d


def roles_de(p):
    """Material palette → editable roles."""
    g = lambda *ks: next((p[k] for k in ks if HEX.match(str(p.get(k, "")))), None)
    r = {"base": g("surface"), "manto": g("surface_container_lowest", "surface_container_low", "surface"),
         "sup0": g("surface_container"), "sup1": g("surface_container_high", "surface_variant"), "sup2": g("surface_container_highest", "outline_variant"),
         "texto": g("on_surface"), "sub": g("on_surface_variant"), "borde": g("outline"),
         "a1": g("primary"), "a2": g("secondary"), "a3": g("tertiary"), "err": g("error")}
    for i, c in enumerate(ANSI): r["t%d" % i] = g("terminal_normal_" + c)
    base = desde_colores(r["a1"] or "#7aa2f7")
    for i, c in enumerate(base["ansi"]): r.setdefault("t%d" % i, c); r["t%d" % i] = r["t%d" % i] or c
    for k in CLAVES:
        if not r.get(k): r[k] = base.get(k, "#808080")
    return r


def a_paleta(r):
    t = {k: r[k] for k in CLAVES if not re.match(r"^t\d$", k)}
    t["ansi"] = tuple(r["t%d" % i] for i in range(6))
    claro = sum(int(r["base"][i:i + 2], 16) for i in (1, 3, 5)) / 765 > 0.5
    t["modo"] = "light" if claro else "dark"
    return construir_paleta(t), claro


def es_claro(r):
    return sum(int(r["base"][i:i + 2], 16) for i in (1, 3, 5)) / 765 > 0.5


def luminancia(h):
    c = [int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)]
    c = [x / 12.92 if x <= 0.03928 else ((x + 0.055) / 1.055) ** 2.4 for x in c]
    return 0.2126 * c[0] + 0.7152 * c[1] + 0.0722 * c[2]


def ratio(a, b):
    la, lb = sorted((luminancia(a), luminancia(b)), reverse=True)
    return (la + 0.05) / (lb + 0.05)


def plano(t):
    """desde_colores() output → draft roles (its terminal colours come as a tuple)."""
    r = {k: v for k, v in t.items() if k != "ansi"}
    for i, c in enumerate(t["ansi"]): r["t%d" % i] = c
    return r


def generar(r, semilla=None):
    """Random but harmonious: a base hue and one of four classic schemes for the other two accents."""
    g = random.Random(semilla)
    h = g.random(); s = g.uniform(0.55, 0.9); l = g.uniform(0.62, 0.74)
    esquema = g.choice(((0.08, 0.16), (0.5, 0.58), (0.33, 0.66), (0.42, 0.58)))   # analogous, complementary, triad, split
    a1, a2, a3 = (_hex(h + d, s, l) for d in (0,) + esquema)
    return retocar(plano(desde_colores(a1, a2, a3, es_claro(r))), "contraste")   # random never means unreadable


def retocar(r, como):
    """One-tap adjustments on the whole draft. Accents and terminal: vivo/suave (saturation); every colour: calido/frio
    (hue towards orange / blue); claro/oscuro rebuilds the backgrounds and text around the same accents; contraste
    makes text, soft text and borders readable against the background."""
    r = dict(r)
    acentos = ("a1", "a2", "a3", "err") + tuple("t%d" % i for i in range(6))
    if como in ("vivo", "suave"):
        f = 1.25 if como == "vivo" else 0.75
        for k in acentos:
            h, s, l = _hsl(r[k]); r[k] = _hex(h, s * f, l)
    elif como in ("calido", "frio"):
        objetivo = 0.08 if como == "calido" else 0.6   # orange / blue
        for k in CLAVES:
            h, s, l = _hsl(r[k]); d = ((objetivo - h + 0.5) % 1) - 0.5   # shortest way round the colour wheel
            r[k] = _hex(h + d * 0.12, s, l)
    elif como in ("claro", "oscuro"):
        if (como == "claro") != es_claro(r):
            # back and forth without touching anything returns exactly the colours you had, not an approximation
            prev, hecho = r.pop("_previo", None), r.pop("_volteado", None)
            antes = {k: r[k] for k in CLAVES}
            r = dict(prev) if prev and hecho == antes else voltear(r, como == "claro")
            r["_previo"], r["_volteado"] = antes, {k: r[k] for k in CLAVES}
    elif como == "contraste":
        claro = es_claro(r)
        for k, minimo in (("texto", 7), ("sub", 4.5), ("borde", 2), ("a1", 3), ("a2", 3), ("a3", 3)):
            h, s, l = _hsl(r[k]); paso = -0.02 if claro else 0.02
            while ratio(r[k], r["base"]) < minimo and 0 < l < 1:
                l += paso; r[k] = _hex(h, s, l)
    else:
        sys.exit("Retoque desconocido: " + como)
    return r


def voltear(r, claro):
    """Same palette on the other side (light <-> dark). Lightness comes from a readable generated palette; the hue
    and saturation of every colour the user picked (tinted backgrounds included) are kept."""
    t = plano(desde_colores(r["a1"], r["a2"], r["a3"], claro))
    r = dict(r)
    for k in CLAVES:
        h, s, l = _hsl(r[k])
        if k in ("a1", "a2", "a3"):
            l = min(l, 0.45) if claro else max(l, 0.62)   # an accent picked on dark can be too pale on light (and back)
        else:
            l = _hsl(t[k])[2]
            if k in ("base", "manto", "sup0", "sup1", "sup2") and claro: s = min(s, 0.6)   # light tinted backgrounds, not neon
        r[k] = _hex(h, s, l)
    return r


def ambos(d):
    """Palette file (either format) → {"dark": …, "light": …} in Material keys; a side it lacks is made with voltear()."""
    from paleta_formato import normalizar
    tiene = lambda l: isinstance(d, dict) and isinstance(d.get(l), dict)
    if tiene("dark") and tiene("light") and d["light"] != d["dark"]:
        return {"dark": normalizar(d, "dark"), "light": normalizar(d, "light")}
    p = normalizar(d, "dark"); r = roles_de(p); claro = es_claro(r)
    otro = a_paleta(voltear(r, not claro))[0]
    return {"dark": otro, "light": p} if claro else {"dark": p, "light": otro}


def escribir(ruta, datos):
    tmp = ruta + ".tmp"
    with open(tmp, "w") as f: json.dump(datos, f, indent=1)
    os.replace(tmp, ruta)


def main(a):
    orden = a[0]
    if orden == "empezar":
        if a[2] == "vacia": r = roles_de(construir_paleta(desde_colores("#7aa2f7")))
        else: r = roles_de(lado(json.load(open(a[2]))))
        escribir(a[1], r)
    elif orden == "poner":
        # poner <draft> <role> <#hex> [<role> <#hex> …]: several at once (the simple editor also adjusts related shades)
        r = json.load(open(a[1])); pares = a[2:]
        if not pares or len(pares) % 2: sys.exit("Uso: poner <borrador> <color> <#rrggbb> …")
        for k, v in zip(pares[::2], pares[1::2]):
            v = "#" + v.lstrip("#").lower()
            if k not in CLAVES: sys.exit("Color desconocido: " + k)
            if not HEX.match(v): sys.exit("Color no válido: " + v)
            r[k] = v
        escribir(a[1], r)
    elif orden == "ver":
        r = json.load(open(a[1]))
        print(json.dumps([[k, n, g, r.get(k, "")] for k, n, g in ROLES], ensure_ascii=False))
    elif orden == "construir":
        p, claro = a_paleta(json.load(open(a[1])))
        escribir(a[2], dict(ambos({"dark": p}), nombre=a[3]))   # both sides: the light/dark switch keeps these colours
    elif orden == "lado":   # lado <palette.json> <dark|light> <out.json>: that side, made if the file lacks it
        escribir(a[3], ambos(json.load(open(a[1])))[a[2]])
    elif orden == "exportar":
        d = json.load(open(a[1]))
        escribir(a[2], {"irokai": "paleta", "version": 1, "nombre": a[3], "roles": roles_de(lado(d)), "dark": lado(d)})
    elif orden == "importar":
        d = json.load(open(a[1]))
        if not isinstance(d, dict) or not isinstance(d.get("dark"), dict): sys.exit("No es una paleta de Irokai")
        # only colour keys with hex values: anything else is dropped
        p = {k: v for k, v in d["dark"].items() if re.match(r"^[a-z_]{2,40}$", k) and isinstance(v, str) and HEX.match(v)}
        if not (p.get("primary") and p.get("surface")): sys.exit("A la paleta le faltan colores")
        nombre = re.sub(r"[^A-Za-z0-9_-]", "", str(d.get("nombre", "importada")).replace(" ", "-"))[:40] or "importada"
        if nombre in ("IrokaiFija", "IrokaiViva", "Borrador"): nombre += "-1"
        dest, n = os.path.join(a[2], nombre + ".json"), 1
        while os.path.exists(dest): n += 1; dest = os.path.join(a[2], "%s-%d.json" % (nombre, n))
        os.makedirs(a[2], exist_ok=True)
        escribir(dest, {"nombre": str(d.get("nombre", nombre))[:40], "dark": p})
        print(os.path.basename(dest)[:-5])
    elif orden == "generar":
        escribir(a[1], generar(json.load(open(a[1])), a[2] if len(a) > 2 and a[2] else None))   # (an empty seed from the CLI = random, not always the same)
    elif orden == "retocar":
        escribir(a[1], retocar(json.load(open(a[1])), a[2]))
    elif orden == "contraste":
        r = json.load(open(a[1]))
        print(json.dumps({k: round(ratio(r[k], r["base"]), 2) for k in ("texto", "sub", "a1")}))
    elif orden == "muestras":
        p = lado(json.load(open(a[1])))
        print(",".join(p.get(k, "") for k in ("surface", "surface_container_high", "on_surface", "primary", "secondary", "tertiary", "error", "outline")))
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main(sys.argv[1:])
