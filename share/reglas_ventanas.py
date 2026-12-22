#!/usr/bin/env python3
"""How each app opens: floating, maximised, on its own workspace, translucent (Centre → Apps y arranque, "irokai reglas").
Stored in ~/.config/irokai/ventanas.json and written to ~/.config/hypr/config/irokai-ventanas-usuario.lua, which Hyprland
loads after Irokai's own rules, so yours win. On sway and niri the output is the file Irokai's config includes there
(irokai-ventanas.conf / .kdl): the ending of <output> says which one to write.

Usage: reglas_ventanas.py <ventanas.json> <output.lua|.conf|.kdl> listar
     … poner <class> abrir normal|flotante|mosaico|maximizada|completa
     … poner <class> escritorio 0-10 (0 = wherever you are) · poner <class> opacidad 0.3-1
     … anadir <class> · quitar <class> · generar"""
import json, os, re, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from escritura import escribir

ABRIR = {"normal": "", "flotante": "float = true, center = true", "mosaico": "tile = true", "maximizada": "maximize = true", "completa": "fullscreen = true"}
DEFECTO = {"abrir": "normal", "escritorio": 0, "opacidad": 1}


def clase_valida(c):
    return isinstance(c, str) and 0 < len(c) <= 120 and c == c.strip() and not re.search(r"[\x00-\x1f\x7f]", c)


def limpiar(v):
    """Only known keys with sane values: the file may have been edited by hand or come from a backup."""
    r = dict(DEFECTO)
    if not isinstance(v, dict): return r
    if isinstance(v.get("abrir"), str) and v["abrir"] in ABRIR: r["abrir"] = v["abrir"]
    n = v.get("escritorio")
    if type(n) is int and 0 <= n <= 10: r["escritorio"] = n
    o = v.get("opacidad")
    if type(o) in (int, float) and 0.3 <= o <= 1: r["opacidad"] = round(o, 2)
    return r


def leer(js):
    try: d = json.load(open(js, encoding="utf-8"))
    except (OSError, ValueError): return {}
    return {c: limpiar(v) for c, v in d.items() if clase_valida(c)} if isinstance(d, dict) else {}


def patron(clase):
    """The class as an exact regex, inside a Lua string."""
    er = re.sub(r"([^\w\s-])", r"\\\1", clase, flags=re.ASCII) if clase.isascii() else re.sub(r"([\\.^$|()\[\]{}*+?])", r"\\\1", clase)
    return ("^(" + er + ")$").replace("\\", "\\\\").replace('"', '\\"')


def simple(clase):
    """The class as an exact regex for sway and niri: anything that could end the string or the block is «any character»."""
    return "^" + re.sub(r"""["'\\\[\]{}$#;,^|()*+?.]""", ".", clase) + "$"


def sway(v, c):
    """sway tiles fill the screen already, so «maximizada» has nothing to ask for. X11 ones go by class, the rest by app_id."""
    e = [x for x in ({"flotante": "floating enable, move position center", "mosaico": "floating disable", "completa": "fullscreen enable"}.get(v["abrir"]),
                     f'opacity {v["opacidad"]:g}' if v["opacidad"] < 1 else "") if x]
    for q in ("app_id", "class"):
        if v["escritorio"]: yield f'assign [{q}="{simple(c)}"] workspace number {v["escritorio"]}'
        if e: yield f'for_window [{q}="{simple(c)}"] {", ".join(e)}'


def niri(v, c):
    """niri's workspaces come and go: only named ones can be asked for, so «escritorio» isn't written."""
    e = [x for x in ({"flotante": "open-floating true", "mosaico": "open-floating false", "maximizada": "open-maximized true", "completa": "open-fullscreen true"}.get(v["abrir"]),
                     f'opacity {float(v["opacidad"])}' if v["opacidad"] < 1 else "") if x]
    if e: yield "\n".join(["window-rule {", f'    match app-id="{simple(c)}"'] + ["    " + x for x in e] + ["}"])


def generar(reglas, salida):
    otro = {".conf": (sway, "#"), ".kdl": (niri, "//")}.get(os.path.splitext(salida)[1])
    if otro:
        out = [f"{otro[1]} Generado por «irokai reglas». No lo edites: se vuelve a escribir."] + [l for c, v in sorted(reglas.items()) for l in otro[0](v, c)]
        escribir(salida, "\n".join(out) + "\n"); return
    out = ["-- 色界 Irokai · cómo se abre cada app (lo escribe «irokai reglas» desde el Centro: no lo edites a mano)"]
    for i, (c, v) in enumerate(sorted(reglas.items()), 1):
        efectos = [ABRIR[v["abrir"]]] if ABRIR[v["abrir"]] else []
        if v["escritorio"]: efectos.append(f'workspace = "{v["escritorio"]}"')
        if v["opacidad"] < 1: efectos.append(f'opacity = "{v["opacidad"]:g} override {v["opacidad"]:g} override"')
        if efectos: out.append(f'hl.window_rule({{ name = "irokai-usuario-{i}", match = {{ class = "{patron(c)}" }}, {", ".join(efectos)} }})')
    escribir(salida, "\n".join(out) + "\n")


def main(a):
    js, salida, orden = a[:3]
    reglas = leer(js)
    if orden == "listar" and len(a) == 3:
        print(json.dumps([dict(v, clase=c) for c, v in sorted(reglas.items())], ensure_ascii=False)); return
    if orden != "generar":
        if len(a) < 4 or not clase_valida(a[3]): raise ValueError("Falta la app (su clase de ventana)")
        clase = a[3]
        if orden == "anadir": reglas.setdefault(clase, dict(DEFECTO))
        elif orden == "quitar": reglas.pop(clase, None)
        elif orden == "poner" and len(a) == 6:
            clave, valor = a[4], a[5]
            try: v = {"abrir": str, "escritorio": int, "opacidad": float}[clave](valor)
            except (KeyError, ValueError): raise ValueError(f"No entiendo «{clave} {valor}»")
            nueva = dict(reglas.get(clase, DEFECTO)); nueva[clave] = v
            if limpiar(nueva)[clave] != (round(v, 2) if clave == "opacidad" else v): raise ValueError(f"«{valor}» no vale para {clave}")
            reglas[clase] = limpiar(nueva)
        else: sys.exit(__doc__)
        escribir(js, json.dumps(reglas, ensure_ascii=False, indent=1) + "\n")
    generar(reglas, salida)


if __name__ == "__main__":
    if len(sys.argv) < 4: sys.exit(__doc__)
    try: main(sys.argv[1:])
    except ValueError as e: sys.exit(str(e))
