#!/usr/bin/env python3
"""What the Centre asks the compositor, from the JSON answers on stdin (see compositor_datos in 72-settings.sh).

Reads any number of JSON values one after another, so it takes "hyprctl -j --batch" as it comes and also the desktop's own
list of screens. Prints eight lines; whatever is missing stays at its default."""
import json, re, sys


def valores(texto):
    d, i = json.JSONDecoder(), 0
    while True:
        m = re.compile(r"[\[{]").search(texto, i)
        if not m: return
        try: v, i = d.raw_decode(texto, m.start())
        except ValueError: i = m.start() + 1; continue
        yield v


def datos(texto):
    pantallas, raton, op = [], False, {}
    for v in valores(texto):
        if isinstance(v, list): pantallas = [m for m in v if isinstance(m, dict)] or pantallas
        elif "option" in v: op[v["option"].split("input:")[-1]] = v
        elif "mice" in v: raton = "touchpad" in json.dumps(v).lower()
    hz = set()
    for m in pantallas:
        for x in m.get("availableModes") or []:
            a = re.match(r"(\d+)x(\d+)@([\d.]+)", str(x))
            if a and (int(a[1]), int(a[2])) == (m.get("width"), m.get("height")): hz.add(round(float(a[3])))
    si = lambda k: "si" if op.get(k, {}).get("bool") or op.get(k, {}).get("int") else "no"
    vel = op.get("sensitivity", {}).get("float")
    return [",".join(map(str, sorted(hz))), "true" if len(pantallas) > 1 else "false",
            re.sub(r"[^a-z,]", "", str(op.get("kb_layout", {}).get("str", ""))), "" if vel is None else f"{vel:.6f}",
            "no" if str(op.get("accel_profile", {}).get("str", "")).startswith("flat") else "si",
            si("touchpad:natural_scroll"), si("touchpad:tap_to_click"), "si" if raton else "no"]


if __name__ == "__main__":
    print("\n".join(datos(sys.stdin.read())))
