#!/usr/bin/env python3
"""Widgets de escritorio de una instalación nueva: reloj, tiempo, sistema y música de Irokai, colocados según el
tamaño de la pantalla, más las ondas de Noctalia. Solo si aún no hay widgets de Irokai (no pisa lo del usuario).
Escritura atómica: Noctalia vigila settings.toml y puede estar en marcha.
Uso: widgets_iniciales.py <settings.toml> <salida> <ancho> <alto>   → «puestos» o «ya había»"""
import os, re, sys


import os as _os, sys as _sys; _sys.path.insert(0, _os.path.dirname(_os.path.abspath(__file__)))
from escritura import escribir as escribir_atomico
def orden_escritorio(s, nuevos, delante=False):
    """Añade ids a widget_order de [desktop_widgets] (no a la de la pantalla de bloqueo, que también tiene una)."""
    m = re.search(r"(?m)^\[desktop_widgets\][ \t]*\n", s)
    if not m:
        return s
    sig = re.search(r"(?m)^\[", s[m.end():]); fin = m.end() + sig.start() if sig else len(s)
    sec = s[m.end():fin]
    o = re.search(r"(?ms)^widget_order = \[(.*?)\]", sec)
    ids = re.findall(r'"([^"]+)"', o.group(1)) if o else []
    nuevos = [x for x in nuevos if x not in ids]
    ids = nuevos + ids if delante else ids + nuevos
    linea = "widget_order = [ " + ", ".join(f'"{x}"' for x in ids) + " ]"
    sec = sec[:o.start()] + linea + sec[o.end():] if o else linea + "\n" + sec
    return s[:m.end()] + sec + s[fin:]


def poner(s, n, w, h):
    if "irokai/escritorio:" in s:
        return s, False
    if "[desktop_widgets]" not in s:
        s = s.rstrip("\n") + (f'\n\n[desktop_widgets]\nenabled = true\nschema_version = 2\nwidget_order = [ "ondas@{n}" ]\n'
                              f'\n    [desktop_widgets.widget."ondas@{n}"]\n    cx = {w * .5:.1f}\n    cy = {h * .5:.1f}\n    output = "{n}"\n'
                              f'    placement_height = {h:.1f}\n    placement_width = {w:.1f}\n    rotation = 0.0\n    type = "fancy_audio_visualizer"\n'
                              f'\n        [desktop_widgets.widget."ondas@{n}".settings]\n        visualization_mode = "bars_rings"\n')
    nuevos = {"irk-reloj": ("reloj", 172, h * .20), "irk-tiempo": ("tiempo", w - 200, h * .21),
              "irk-sistema": ("sistema", w - 200, h * .60), "irk-musica": ("musica", 220, h * .80)}
    # el reproductor de Irokai sustituye al de Noctalia (mismo estilo que «Sistema»)
    s = re.sub(r'\n    \[desktop_widgets\.widget\."musica@[^"]+"\](?:\n(?!\n?    \[desktop_widgets\.widget\.")(?!\n\[)[^\n]*)*', '', s)
    s = re.sub(r'"musica@[^"]+",? ?', '', s)
    s = orden_escritorio(s, [f"{k}@{n}" for k in nuevos])
    bloques = "".join(f'\n    [desktop_widgets.widget."{k}@{n}"]\n    cx = {x:.1f}\n    cy = {y:.1f}\n    output = "{n}"\n'
                      f'    placement_height = {h:.1f}\n    placement_width = {w:.1f}\n    rotation = 0.0\n    type = "irokai/escritorio:{t}"\n'
                      for k, (t, x, y) in nuevos.items())
    i = s.find("\n[", s.find("[desktop_widgets]") + 1)
    return (s + bloques if i < 0 else s[:i] + bloques + s[i:]), True


if __name__ == "__main__":
    if len(sys.argv) != 5 or not re.fullmatch(r"[\w.-]+", sys.argv[2]):
        sys.exit(__doc__)
    p = sys.argv[1]
    s = open(p, encoding="utf-8").read() if os.path.exists(p) else ""
    s, hecho = poner(s, sys.argv[2], float(sys.argv[3]), float(sys.argv[4]))
    if hecho:
        os.makedirs(os.path.dirname(p) or ".", exist_ok=True)
        escribir_atomico(p, s)
    print("puestos" if hecho else "ya había")
