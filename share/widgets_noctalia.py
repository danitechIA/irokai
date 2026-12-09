#!/usr/bin/env python3
"""Brings Irokai 2 (Noctalia) desktop widgets over to Irokai 3: reads [desktop_widgets] from Noctalia's settings.toml
and prints the Irokai Shell widget list (the "widgets" key of shell.json), in the same place and with the same options.

  widgets_noctalia.py [settings.toml]      → JSON (a list; empty if there's nothing to bring over)

Anything without an equivalent is skipped (nothing is made up): only types and values Irokai 3 knows come out.
"""
import json, math, sys
from pathlib import Path
try:
    import tomllib
except ImportError:  # pragma: no cover (Python < 3.11)
    tomllib = None

LETRAS = {"Irokai Display", "Irokai Display Bold", "Michroma", "Orbitron", "Syncopate", "Audiowide", "Zen Dots"}
TONO = {"primary": "acento", "secondary": "secundario", "tertiary": "terciario"}
TINTA = {"blanco": "blanco", "negro": "negro", "acento": "acento", "primary": "acento", "secondary": "secundario", "tertiary": "terciario"}


def _num(v, defecto=0.0):
    try:
        x = float(v)
        return x if math.isfinite(x) else defecto
    except (TypeError, ValueError):
        return defecto


def _limitar(v, lo, hi):
    return max(lo, min(hi, v))


def borde_de(w):
    """Bars stuck to an edge: by rotation (π = top, ±π/2 = sides) or by touching the bottom edge."""
    rot = _num(w.get("rotation")) % (2 * math.pi)
    alto, ancho = _num(w.get("placement_height"), 1080) or 1080, _num(w.get("placement_width"), 1920) or 1920
    bw = _num(w.get("box_width"))
    if abs(rot - math.pi) < 0.2:
        return "arriba"
    if abs(rot - math.pi / 2) < 0.2:
        return "derecha"
    if abs(rot - 3 * math.pi / 2) < 0.2:
        return "izquierda"
    if bw >= ancho * 0.8:          # full width: stuck to the bottom
        return "abajo" if _num(w.get("cy")) > alto / 2 else "arriba"
    return "libre"


def convertir(w):
    """One Noctalia widget → one Irokai 3 widget (or None if there's no equivalent)."""
    tipo, s = str(w.get("type", "")), w.get("settings") or {}
    ancho, alto = _num(w.get("placement_width"), 1920) or 1920, _num(w.get("placement_height"), 1080) or 1080
    base = {"x": round(_limitar(_num(w.get("cx")) / ancho, 0.02, 0.98), 4), "y": round(_limitar(_num(w.get("cy")) / alto, 0.04, 0.98), 4)}
    if isinstance(w.get("output"), str) and w["output"] and w["output"] != "FALLBACK":
        base["pantalla"] = w["output"]
    rot = math.degrees(_num(w.get("rotation")))
    if s.get("background") is False:
        base["fondo"] = False
    if s.get("acento") in TONO and TONO[s["acento"]] != "acento":
        base["tono"] = TONO[s["acento"]]

    if tipo in ("audio_visualizer", "fancy_audio_visualizer"):
        o = {"tipo": "barras", **{k: v for k, v in base.items() if k not in ("fondo", "tono")}}
        if tipo == "fancy_audio_visualizer" and "ring" in str(s.get("mode", "")):
            o["variante"] = "anillo"
        else:
            o["variante"] = "espejo" if s.get("mirrored") else "barras"
            b = borde_de(w)
            if b != "libre":
                o["borde"] = b
            bh = _num(w.get("box_height"))
            if bh:
                o["alto"] = int(_limitar(round(bh / 10) * 10, 40, 500))
        if s.get("bands"):
            o["bandas"] = int(_limitar(round(_num(s["bands"]) / 4) * 4, 12, 128))
        o["soloConMusica"] = False
        return o

    if tipo.endswith(":reloj") or tipo == "clock":
        diseno = s.get("diseno", "moderno")
        if diseno == "dia":
            o = {"tipo": "dia", **{k: v for k, v in base.items() if k not in ("fondo", "tono")}}
            if s.get("letra_dia") in LETRAS:
                o["letra"] = s["letra_dia"]
            if s.get("peso_dia") in ("fino", "negrita"):
                o["peso"] = s["peso_dia"]
            if s.get("idioma_dia") in ("es", "en"):
                o["idioma"] = s["idioma_dia"]
            for de, a in (("fecha_dia", "fecha"), ("hora_dia", "hora"), ("kanji_dia", "kanji"), ("sombra_dia", "sombra")):
                if isinstance(s.get(de), bool):
                    o[a] = s[de]
            if s.get("tamano"):
                o["tamano"] = int(_limitar(round(_num(s["tamano"]) / 4) * 4, 24, 200))
            # the old "tinta_dia = acento" = letters and small text in the main colour
            viejo = s.get("tinta_dia") == "acento" and s.get("texto", "auto") == "auto"
            t1 = "acento" if viejo else TINTA.get(s.get("texto"))
            t2 = "acento" if viejo else TINTA.get(s.get("texto2"))
            if t1 and t1 != "blanco":
                o["colorTexto"] = t1
            if t2:
                o["colorTexto2"] = t2
            if s.get("acento") in TONO and TONO[s["acento"]] != "acento":   # the letters' "acento" = the widget's tint
                for k in ("colorTexto", "colorTexto2"):
                    if o.get(k) == "acento":
                        o[k] = TONO[s["acento"]]
            return o
        o = {"tipo": "reloj", **base, "variante": {"moderno": "moderno", "clasico": "clasico", "minimal": "minimal"}.get(diseno, "moderno")}
        if isinstance(s.get("segundos"), bool):
            o["segundos"] = s["segundos"]
        if isinstance(s.get("ciudad_extra"), str) and s["ciudad_extra"].strip():
            o["ciudadExtra"] = s["ciudad_extra"].strip()[:30]
            o["zonaExtra"] = int(_limitar(_num(s.get("zona_extra"), 9), -12, 14))
    elif tipo.endswith(":tiempo") or tipo == "weather":
        o = {"tipo": "tiempo", **base}
        if isinstance(s.get("dias"), (int, float)) and not isinstance(s.get("dias"), bool):
            o["dias"] = int(_limitar(_num(s["dias"]), 0, 6))
        if isinstance(s.get("detalles"), bool):
            o["detalles"] = s["detalles"]
    elif tipo.endswith(":sistema") or tipo == "system_stat":
        o = {"tipo": "sistema", **base}
        if s.get("graficas", True) is True and tipo.endswith(":sistema"):
            o["variante"] = "grafica"
        for de, a in (("mostrar_gpu", "gpu"), ("mostrar_red", "red"), ("mostrar_disco", "disco")):
            if isinstance(s.get(de), bool):
                o[a] = s[de]
    elif tipo.endswith(":musica") or tipo == "media_player":
        o = {"tipo": "musica", **base}
    else:
        return None
    if abs(rot) >= 1 and abs(rot) <= 45:
        o["rotacion"] = int(round(rot))
    return o


def importar(datos):
    dw = (datos or {}).get("desktop_widgets") or {}
    todos = dw.get("widget") or {}
    orden = [k for k in dw.get("widget_order", []) if k in todos] + [k for k in todos if k not in dw.get("widget_order", [])]
    salida = []
    for k in orden:
        w = todos[k]
        if isinstance(w, dict):
            o = convertir(w)
            if o:
                salida.append(o)
    return salida[:40]


def juntar(ya, nuevos):
    """Irokai 2 widgets are added to the existing ones; one of the same type in almost the same place is already there and isn't duplicated."""
    def igual(a, b):
        return a.get("tipo") == b.get("tipo") and abs(a.get("x", 0) - b.get("x", 0)) < 0.03 and abs(a.get("y", 0) - b.get("y", 0)) < 0.03
    nuevos = [w for w in nuevos if not any(igual(w, v) for v in ya)]
    return len(nuevos), ya + nuevos


def main():
    if len(sys.argv) == 4 and sys.argv[1] == "--juntar":     # --juntar <existing json> <new json> → "n" and the merged list
        n, todos = juntar(json.loads(sys.argv[2] or "[]"), json.loads(sys.argv[3] or "[]"))
        print(n); print(json.dumps(todos, ensure_ascii=False)); return
    ruta = Path(sys.argv[1]) if len(sys.argv) > 1 else Path.home() / ".local/state/noctalia/settings.toml"
    if tomllib is None:
        print("[]"); return
    try:
        datos = tomllib.loads(ruta.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        print("[]"); return
    print(json.dumps(importar(datos), ensure_ascii=False))


if __name__ == "__main__":
    main()
