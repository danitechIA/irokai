#!/usr/bin/env python3
"""¿Qué paquetes retener al actualizar el sistema? (lo usa «irokai actualizar»)

Lee las actualizaciones pendientes («pacman -Qu») y las series certificadas por el autor (version.json de la web,
o compatibilidad.conf si no hay internet). Si llega un Hyprland, un Quickshell o un Noctalia de una serie sin certificar, propone
retener TODA su familia: retener solo Hyprland y actualizar sus librerías (hyprutils, aquamarine…) lo rompería.
Uso: actualizar_seguro.py <pendientes.txt> <compatibilidad.conf> [version.json]
Salida (stdout): línea 1 = paquetes a retener separados por comas (vacía si nada); resto = explicación.
"""
import json, re, sys

FAMILIAS = {
    "hyprland": ["hyprland", "aquamarine", "hyprutils", "hyprlang", "hyprcursor", "hyprgraphics", "hyprwayland-scanner",
                 "hyprland-qtutils", "hyprland-qt-support", "hyprland-guiutils", "xdg-desktop-portal-hyprland", "hyprtoolkit", "hyprwire"],
    # (Noctalia ya no se retiene en Irokai 3: no es el escritorio, solo el respaldo. Retenerla mientras se actualizaban sus
    #  bibliotecas la rompió el 01/12/2026: libjxl nueva y noctalia vieja → «libjxl.so.0.12: cannot open shared object file»)
    # Irokai 3: el escritorio va sobre Quickshell (y Qt): un Quickshell sin probar se retiene igual que un Hyprland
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
try:  # sin internet: lo probado con esta versión de Irokai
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

# Qt: Quickshell usa partes internas de Qt y se compila contra una versión exacta. Si llega un Qt nuevo sin un Quickshell
# recompilado en la misma tanda, el escritorio puede colgarse («Quickshell was built against Qt X but the system has updated…»):
# se retiene todo Qt 6 hasta que llegue el Quickshell nuevo (01/12/2026: Arch subió Qt 6.12.1 antes de recompilarlo).
import shutil
qt = pendientes.get("qt6-base")
if qt and qt[0].split("-")[0] != qt[1].split("-")[0] and not any(q in pendientes for q in FAMILIAS["quickshell"]) and \
        (shutil.which("qs") or shutil.which("quickshell")):
    retener += sorted(p for p in pendientes if p.startswith("qt6-") and p not in retener)
    avisos.append(f"Qt {qt[1]} llega sin un Quickshell recompilado para él (el escritorio podría colgarse): se espera a que llegue")

print(",".join(retener))
for a in avisos: print(a)
