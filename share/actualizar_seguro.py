#!/usr/bin/env python3
"""Which packages to hold back when updating the system? (used by "irokai actualizar")

Reads the pending updates ("pacman -Qu") and the series the author has certified (version.json from the website,
or compatibilidad.conf when offline). If a Hyprland, Quickshell or Noctalia from an uncertified series arrives, it
proposes holding back its WHOLE family: holding only Hyprland while its libraries (hyprutils, aquamarine…) update
would break it.
Usage: actualizar_seguro.py <pending.txt> <compatibilidad.conf> [version.json]
Output (stdout): line 1 = packages to hold, comma-separated (empty if none); the rest = explanation.
"""
import json, re, sys

FAMILIAS = {
    "hyprland": ["hyprland", "aquamarine", "hyprutils", "hyprlang", "hyprcursor", "hyprgraphics", "hyprwayland-scanner",
                 "hyprland-qtutils", "hyprland-qt-support", "hyprland-guiutils", "xdg-desktop-portal-hyprland", "hyprtoolkit", "hyprwire"],
    # (Noctalia isn't held back: it isn't the desktop, only the fallback. Holding it while its libraries updated broke
    #  it: new libjxl with old noctalia → "libjxl.so.0.12: cannot open shared object file")
    # the desktop runs on Quickshell (and Qt): an untested Quickshell is held back just like a Hyprland
    "quickshell": ["quickshell", "quickshell-git"],
}

def serie(v):  # "0.56.2-4.1" → "0.56"
    m = re.match(r"(?:\d+:)?(\d+)\.(\d+)", v)
    return f"{m[1]}.{m[2]}" if m else v

pend_txt, compat, vjson = sys.argv[1], sys.argv[2], (sys.argv[3] if len(sys.argv) > 3 else "")
pendientes = {}
for l in open(pend_txt, encoding="utf-8"):
    m = re.match(r"(\S+)\s+(\S+)\s+->\s+(\S+)", l)
    if m: pendientes[m[1]] = (m[2], m[3])

cert = {}
try:
    d = json.load(open(vjson)) if vjson else {}
    for k, v in (d.get("certificado") or {}).items(): cert[k] = set(v if isinstance(v, list) else [v])
    for k, v in (d.get("probado") or {}).items(): cert.setdefault(k, set()).add(serie(v))
except Exception:
    pass
try:  # offline: what was tested with this Irokai version
    for k, v in re.findall(r'(HYPRLAND|NOCTALIA|QUICKSHELL)_PROBADO="([^"]+)"', open(compat).read()):
        cert.setdefault(k.lower(), set()).add(serie(v))
except OSError:
    pass

retener, avisos = [], []
for fam, paquetes in FAMILIAS.items():
    nuevo = pendientes.get(fam) or pendientes.get(f"{fam}-shell")
    if not nuevo: continue
    if cert.get(fam) and serie(nuevo[1]) not in cert[fam]:
        retener += [p for p in paquetes if p in pendientes]
        avisos.append(f"{fam} {nuevo[1]} aún no está probado con Irokai (certificado: {', '.join(sorted(cert[fam]))})")

# Qt: Quickshell uses Qt internals and is built against an exact version. If a new Qt arrives without a Quickshell
# rebuilt in the same batch, the desktop can hang ("Quickshell was built against Qt X but the system has updated…"),
# so all of Qt 6 is held back until the new Quickshell lands.
import shutil
qt = pendientes.get("qt6-base")
if qt and qt[0].split("-")[0] != qt[1].split("-")[0] and not any(q in pendientes for q in FAMILIAS["quickshell"]) and \
        (shutil.which("qs") or shutil.which("quickshell")):
    retener += sorted(p for p in pendientes if p.startswith("qt6-") and p not in retener)
    avisos.append(f"Qt {qt[1]} llega sin un Quickshell recompilado para él (el escritorio podría colgarse): se espera a que llegue")

print(",".join(retener))
for a in avisos: print(a)
