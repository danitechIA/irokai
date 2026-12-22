#!/usr/bin/env python3
"""Which screens are used, where they sit, their refresh rate and scale, on sway and niri (bin/pantallas does it on Hyprland).
Usage: salidas.py externa|portatil|ambas|izquierda|derecha|arriba|abajo|ciclo|restaurar|estado|json

Everything is applied live and nothing is written to the compositor's own configuration: entering again without Irokai
always lights every screen. The chosen mode is kept in the same two files as on Hyprland. With no external screen the
laptop's panel is always on, whatever the saved mode says: never a black screen."""
import json, os, re, subprocess, sys, time

CASA = os.path.expanduser("~/.config/hypr")
MODO, POS = os.path.join(CASA, ".modo-pantallas"), os.path.join(CASA, ".posicion-pantalla")
ESTADO = os.path.join(os.environ.get("XDG_STATE_HOME") or os.path.expanduser("~/.local/state"), "irokai")
HZ, ESCALADAS = os.path.join(ESTADO, ".hz"), os.path.join(ESTADO, ".escaladas")     # rate chosen · screens whose scale Irokai changed
CONF = os.path.expanduser("~/.config/irokai/irokai.conf")
POSICIONES = ("izquierda", "derecha", "arriba", "abajo")
INTERNAS = ("eDP", "LVDS", "DSI") + tuple(filter(None, [os.environ.get("IROKAI_INTERNA")]))     # (the variable: tests without a real panel)


def leer(p, serie, validos):
    try:
        with open(p, encoding="utf-8") as f: v = f.read().strip()
    except OSError:
        return serie
    return v if v in validos else serie


def guardar(p, v):
    os.makedirs(os.path.dirname(p), exist_ok=True)
    with open(p, "w", encoding="utf-8") as f:
        f.write(v + "\n")


def sale(*orden):
    return subprocess.run(orden, capture_output=True, text=True, timeout=5)


class Sway:
    @staticmethod
    def salidas():
        r = []
        for o in json.loads(sale("swaymsg", "-r", "-t", "get_outputs").stdout or "[]"):
            c = o.get("rect") or {}
            m = o.get("current_mode") or {}
            r.append({"n": o["name"], "si": bool(o.get("active")), "x": c.get("x", 0), "y": c.get("y", 0), "w": c.get("width", 0), "h": c.get("height", 0),
                      "escala": o.get("scale") or 1, "modo": (m.get("width", 0), m.get("height", 0), m.get("refresh", 0)),
                      "modos": [(x["width"], x["height"], x["refresh"]) for x in o.get("modes") or []]})
        return r

    @staticmethod
    def encender(n, si): sale("swaymsg", f'output "{n}" {"enable" if si else "disable"}')

    @staticmethod
    def colocar(n, x, y): sale("swaymsg", f'output "{n}" position {x} {y}')

    @staticmethod
    def frecuencia(n, m): sale("swaymsg", f'output "{n}" mode {m[0]}x{m[1]}@{m[2] / 1000:.3f}Hz')

    @staticmethod
    def escalar(n, e): sale("swaymsg", f'output "{n}" scale {e or 1}')


class Niri:
    @staticmethod
    def salidas():
        r = []
        for n, o in json.loads(sale("niri", "msg", "-j", "outputs").stdout or "{}").items():
            c = o.get("logical") or {}
            ms = [(x["width"], x["height"], x["refresh_rate"]) for x in o.get("modes") or []]; i = o.get("current_mode")
            r.append({"n": n, "si": bool(c), "x": c.get("x", 0), "y": c.get("y", 0), "w": c.get("width", 0), "h": c.get("height", 0),
                      "escala": c.get("scale") or 1, "modo": ms[i] if isinstance(i, int) and i < len(ms) else (0, 0, 0), "modos": ms})
        return r

    @staticmethod
    def encender(n, si): sale("niri", "msg", "output", n, "on" if si else "off")

    @staticmethod
    def colocar(n, x, y): sale("niri", "msg", "output", n, "position", "set", str(x), str(y))

    @staticmethod
    def frecuencia(n, m): sale("niri", "msg", "output", n, "mode", f"{m[0]}x{m[1]}@{m[2] / 1000:.3f}")

    @staticmethod
    def escalar(n, e): sale("niri", "msg", "output", n, "scale", e or "auto")


def motor():
    if os.environ.get("NIRI_SOCKET"): return Niri
    if os.environ.get("SWAYSOCK"): return Sway
    raise SystemExit("Las pantallas se cambian desde Irokai en Hyprland, sway y niri")


def sitio(i, e, pos):
    """Top-left corner of the laptop's panel and of the external screen, with nothing below zero (X11 apps get lost there)."""
    return {"izquierda": ((e["w"], 0), (0, 0)), "derecha": ((0, 0), (i["w"], 0)),
            "arriba": ((0, e["h"]), (0, 0)), "abajo": ((0, 0), (0, i["h"]))}[pos]


def mejor_modo(o, hz):
    """The mode with the current resolution closest to the chosen rate ("max": the highest). None: leave it as it is."""
    c = [x for x in o["modos"] if x[:2] == o["modo"][:2]]
    if not c: return None
    b = max(c, key=lambda x: x[2]) if hz == "max" else min(c, key=lambda x: (abs(x[2] / 1000 - float(hz)), -x[2]))
    return b if round(b[2] / 1000) != round(o["modo"][2] / 1000) else None


def afinar(m):
    """Refresh rate and scale, only what was chosen in Irokai: until then they're the compositor's business."""
    hz = ""
    try:
        with open(HZ, encoding="utf-8") as f: hz = f.read().strip()
    except OSError: pass
    if hz != "max" and not re.fullmatch(r"\d{2,3}", hz): hz = ""
    try:
        with open(CONF, encoding="utf-8") as f: conf = dict(re.findall(r'(?m)^(ESCALA_\w+)="?([\d.a-z]+)', f.read()))
    except OSError: conf = {}
    try:
        with open(ESCALADAS, encoding="utf-8") as f: antes = set(f.read().split())
    except OSError: antes = set()
    ahora = set(antes)
    for o in m.salidas():
        if not o["si"]: continue
        b = mejor_modo(o, hz) if hz else None
        if b: m.frecuencia(o["n"], b)
        e = conf.get("ESCALA_PORTATIL" if o["n"].startswith(INTERNAS) else "ESCALA_EXTERNA", "auto")
        if e in ("1", "1.25", "1.5", "2"):
            ahora.add(o["n"])
            if abs(o["escala"] - float(e)) > 0.01: m.escalar(o["n"], e)
        elif o["n"] in antes: ahora.discard(o["n"]); m.escalar(o["n"], None)      # back to automatic: only the ones Irokai had touched
    if ahora != antes: guardar(ESCALADAS, "\n".join(sorted(ahora)))


def aplicar(m, modo, pos):
    s = m.salidas()
    dentro, fuera = [o for o in s if o["n"].startswith(INTERNAS)], [o for o in s if not o["n"].startswith(INTERNAS)]
    if not dentro or not fuera: modo = "ambas"          # a single kind of screen: all of it on
    quiero = {o["n"]: (modo != "externa" if o in dentro else modo != "portatil") for o in s}
    for si in (True, False):                            # first on, then off: there is always one lit
        for o in s:
            if quiero[o["n"]] is si and o["si"] is not si: m.encender(o["n"], si)
    afinar(m)                                           # before placing them: the scale changes how much room each one takes
    if modo != "ambas" or len(dentro) != 1 or len(fuera) != 1: return modo     # with three or more, the compositor's own layout
    for _ in range(20):                                 # one that was off has no size until it lights up
        s = {o["n"]: o for o in m.salidas()}
        i, e = s.get(dentro[0]["n"]), s.get(fuera[0]["n"])
        if i and e and i["w"] and e["w"]: break
        time.sleep(0.1)
    else: return modo
    for o, (x, y) in zip((i, e), sitio(i, e, pos)):
        if (o["x"], o["y"]) != (x, y): m.colocar(o["n"], x, y)
    return modo


def textos():
    """t(text) in the user's language: the same rule and table as share/idioma.sh."""
    try:
        with open(os.path.join(os.environ.get("XDG_CONFIG_HOME") or os.path.expanduser("~/.config"), "irokai/shell.json"), encoding="utf-8") as f: l = json.load(f).get("idioma")
    except (OSError, ValueError, AttributeError): l = None
    if l not in ("es", "en"):
        v = os.environ.get("LC_ALL") or os.environ.get("LC_MESSAGES") or os.environ.get("LANG") or ""
        l = "es" if v in ("", "C", "POSIX") or v[:2] in ("es", "ca", "gl", "eu") or v[:3] == "ast" or v[:2] == "C." else "en"
    if l == "es": return lambda s: s
    with open(os.path.join(os.path.dirname(os.path.realpath(__file__)), "idiomas/terminal-en.tsv"), encoding="utf-8") as f: d = dict(x.rstrip("\n").split("\t", 1) for x in f if "\t" in x)
    return lambda s: d.get(s, s)


def main(a):
    que = a[0] if a else "ciclo"
    modo, pos = leer(MODO, "ambas", ("externa", "portatil", "ambas", "espejo")), leer(POS, "derecha", POSICIONES)
    m = motor()
    if que == "estado":
        t = textos()
        print(f"{t('modo:')} {t(modo)} · {t('externa:')} {t(pos)} · " + " · ".join(f'{o["n"]}: {t("encendida" if o["si"] else "apagada")}' for o in m.salidas())); return
    if que == "json":                                   # the same shape as "hyprctl monitors -j"
        print(json.dumps([{"name": o["n"], "width": o["modo"][0], "height": o["modo"][1], "refreshRate": o["modo"][2] / 1000, "scale": o["escala"],
                           "availableModes": [f"{w}x{h}@{r / 1000:.2f}Hz" for w, h, r in o["modos"]]} for o in m.salidas()])); return
    if que == "restaurar":
        if os.path.exists(MODO): aplicar(m, modo, pos)  # nothing chosen yet: the layout is the compositor's business
        else: afinar(m)
        return
    if que == "ciclo": que = {"externa": "ambas", "ambas": "portatil", "portatil": "externa"}.get(modo, "externa")
    if que in POSICIONES: pos, que = que, "ambas"; guardar(POS, pos)
    if que == "espejo": raise SystemExit(textos()("Duplicar la pantalla solo se puede en Hyprland"))
    if que not in ("externa", "portatil", "ambas"):
        raise SystemExit("Uso: pantallas [ciclo|externa|portatil|ambas|izquierda|derecha|arriba|abajo|restaurar|estado]")
    guardar(MODO, que); print(aplicar(m, que, pos))


if __name__ == "__main__":
    main(sys.argv[1:])
