#!/usr/bin/env python3
"""色界 Irokai · mouse, touchpad and keyboard on sway and niri («irokai raton», «irokai teclado»).

    entrada.py poner <sway|niri> [CLAVE=valor…]   writes the compositor's own file (no values: removes it)
    entrada.py ordenes [CLAVE=valor…]             the same for a running sway, one command per line
    entrada.py estado [CLAVE=valor…]              what is set, in the shape of «hyprctl -j getoption» (compositor_datos.py)

Only what was changed in Irokai is written; the rest stays as the user's config has it."""
import json, os, re, sys
from pathlib import Path

CFG = Path(os.environ.get("XDG_CONFIG_HOME") or Path.home() / ".config")
ARCHIVO = {"sway": CFG / "sway/irokai-entrada.conf", "niri": CFG / "niri/irokai-entrada.kdl"}
VALIDO = {"RATON_VELOCIDAD": r"-?[01](\.\d+)?", "RATON_ACELERACION": "si|no", "RATON_NATURAL": "si|no", "RATON_TOQUE": "si|no", "TECLADO": r"[a-z]{2,8}(,[a-z]{2,8}){0,3}"}
CAMBIO = "grp:alt_shift_toggle"


def leer(args):
    """CLAVE=valor → dict, with only known keys and valid values (they end up inside a config file)."""
    d = dict(a.split("=", 1) for a in args if "=" in a)
    return {k: v for k, v in d.items() if k in VALIDO and re.fullmatch(VALIDO[k], v)}


def sway(v):
    """[(device type, option, value)]"""
    r = []
    for tipo in ("pointer", "touchpad"):
        if "RATON_VELOCIDAD" in v: r.append((tipo, "pointer_accel", v["RATON_VELOCIDAD"]))
        if "RATON_ACELERACION" in v: r.append((tipo, "accel_profile", "adaptive" if v["RATON_ACELERACION"] == "si" else "flat"))
    for k, o in (("RATON_NATURAL", "natural_scroll"), ("RATON_TOQUE", "tap")):
        if k in v: r.append(("touchpad", o, "enabled" if v[k] == "si" else "disabled"))
    if "TECLADO" in v:
        r.append(("keyboard", "xkb_layout", v["TECLADO"]))
        if "," in v["TECLADO"]: r.append(("keyboard", "xkb_options", CAMBIO))
    return [f"input type:{t} {o} {x}" for t, o, x in r]


def suyo(texto, seccion):
    """The user's own lines of a flat niri section: pointer sections in an include replace theirs whole, they aren't merged."""
    t = re.sub(r"(?m)^\s*//.*$", "", texto)
    m = re.search(rf"(?ms)^\s*{seccion}\s*\{{([^{{}}]*)\}}", t)
    return [l.strip() for l in m[1].splitlines() if l.strip()] if m else []


def niri(v, texto):
    f = []
    for sec in ("mouse", "touchpad"):
        pon = {}
        if "RATON_VELOCIDAD" in v: pon["accel-speed"] = f"accel-speed {float(v['RATON_VELOCIDAD'])}"
        if "RATON_ACELERACION" in v: pon["accel-profile"] = 'accel-profile "%s"' % ("adaptive" if v["RATON_ACELERACION"] == "si" else "flat")
        if sec == "touchpad":
            for k, o in (("RATON_NATURAL", "natural-scroll"), ("RATON_TOQUE", "tap")):
                if k in v: pon[o] = o if v[k] == "si" else ""
        if pon:
            f += [f"    {sec} {{"] + ["        " + l for l in suyo(texto, sec) if re.split(r"[\s;]", l)[0] not in pon] + ["        " + l for l in pon.values() if l] + ["    }"]
    if "TECLADO" in v:
        op = f'\n            options "{CAMBIO}"' if "," in v["TECLADO"] else ""
        f += ["    keyboard {", "        xkb {", f'            layout "{v["TECLADO"]}"{op}', "        }", "    }"]
    return ["input {"] + f + ["}"] if f else []


def poner(c, v):
    p = ARCHIVO[c]
    if c == "sway": l = sway(v)
    else:
        suya = CFG / "niri/config.kdl"
        l = niri(v, suya.read_text(encoding="utf-8") if suya.exists() else "")
    m = "#" if c == "sway" else "//"
    # (the file always exists: niri refuses a config that includes a missing one)
    p.parent.mkdir(parents=True, exist_ok=True)
    t = p.with_name(p.name + ".tmp"); t.write_text("\n".join([f"{m} Generado por «irokai raton» y «irokai teclado». No lo edites: se vuelve a escribir."] + l) + "\n", encoding="utf-8"); os.replace(t, p)


def estado(v):
    r = [{"option": "input:kb_layout", "str": v.get("TECLADO", "")}, {"option": "input:accel_profile", "str": "flat" if v.get("RATON_ACELERACION") == "no" else ""},
         {"option": "input:touchpad:natural_scroll", "bool": v.get("RATON_NATURAL") == "si"}, {"option": "input:touchpad:tap_to_click", "bool": v.get("RATON_TOQUE") == "si"}]
    if "RATON_VELOCIDAD" in v: r.append({"option": "input:sensitivity", "float": float(v["RATON_VELOCIDAD"])})
    try: aparatos = Path(os.environ.get("IROKAI_ENTRADAS", "/proc/bus/input/devices")).read_text(errors="replace")
    except OSError: aparatos = ""
    return r + [{"mice": re.findall(r'(?im)^N: Name="(.*touchpad.*)"$', aparatos)}]


if __name__ == "__main__":
    a = sys.argv[1:]
    if len(a) >= 2 and a[0] == "poner" and a[1] in ARCHIVO: poner(a[1], leer(a[2:]))
    elif a and a[0] == "ordenes": print("\n".join(sway(leer(a[1:]))))
    elif a and a[0] == "estado": print("\n".join(json.dumps(x) for x in estado(leer(a[1:]))))
    else: raise SystemExit("Uso: entrada.py poner <sway|niri> | ordenes | estado  [CLAVE=valor…]")
