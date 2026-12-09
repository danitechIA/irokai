#!/usr/bin/env python3
"""Installed apps (.desktop files) as JSON, for Irokai's launcher (Super+S).

Output: [{id, ruta, nombre, desc, icono, claves}, …]
"""
import configparser
import json
import os
import re
import sys

DIRS = ["/usr/share/applications", "~/.local/share/applications",
        "/var/lib/flatpak/exports/share/applications", "~/.local/share/flatpak/exports/share/applications"]
idioma = (os.environ.get("LANG") or "es")[:2]


def loc(sec, k):
    return sec.get(f"{k}[{idioma}]") or sec.get(k) or ""


apps, vistos = [], set()
# the ones in ~/.local win (the user can override a system one)
for d in reversed(DIRS):
    d = os.path.expanduser(d)
    if not os.path.isdir(d):
        continue
    for f in sorted(os.listdir(d)):
        if not f.endswith(".desktop"):
            continue
        app_id = f[:-8]
        if app_id in vistos:
            continue
        cp = configparser.RawConfigParser(strict=False, interpolation=None)
        cp.optionxform = str
        try:
            cp.read(os.path.join(d, f), encoding="utf-8")
            s = cp["Desktop Entry"]
        except Exception:
            continue
        if s.get("NoDisplay") == "true" or s.get("Hidden") == "true" or s.get("Type", "Application") != "Application":
            continue
        vistos.add(app_id)
        apps.append({"id": app_id, "ruta": os.path.join(d, f), "nombre": loc(s, "Name") or app_id,
                     "desc": loc(s, "Comment") or loc(s, "GenericName"), "icono": s.get("Icon", ""),
                     "claves": (loc(s, "Keywords") + " " + s.get("Categories", "")).replace(";", " ")})
apps.sort(key=lambda a: a["nombre"].lower())
if "--rapida" in sys.argv:   # to pick the Super+W app: browsers first; only ids that "_ajuste" accepts
    apps = [{"id": a["id"], "n": a["nombre"]} for a in
            sorted(apps, key=lambda a: "WebBrowser" not in a["claves"].split()) if re.fullmatch(r"[A-Za-z0-9._+@-]+", a["id"])]
print(json.dumps(apps, ensure_ascii=False))
