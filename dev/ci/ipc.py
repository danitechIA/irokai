#!/usr/bin/env python3
"""Comprueba que cada orden IPC que manda Irokai al escritorio («qs … ipc call <destino> <función>», también vía
qs_ipc/QS en el CLI, los atajos de Hyprland y las pruebas) existe en algún IpcHandler de shell/. Sin esto, una orden
mal escrita no da error: simplemente no pasa nada (como pasó con «_mosaico» en el CLI)."""
import glob, os, re, sys

R = os.path.dirname(os.path.abspath(__file__)) + "/../.."
destinos = {}
for f in glob.glob(f"{R}/shell/**/*.qml", recursive=True):
    t = open(f, encoding="utf-8").read()
    for m in re.finditer(r"IpcHandler\s*\{(.*?)\n\s{4}\}", t, re.S):
        bloque = m.group(1)
        d = re.search(r'target:\s*"([^"]+)"', bloque)
        if d:
            destinos.setdefault(d.group(1), set()).update(re.findall(r"function\s+(\w+)\s*\(", bloque))

usos = []
fuentes = [f"{R}/bin/irokai", *glob.glob(f"{R}/config/hypr/*.lua"), *glob.glob(f"{R}/dev/ci/*.sh"), f"{R}/dev/recorrido-shell.sh"]
for f in fuentes:
    t = open(f, encoding="utf-8").read()
    for patron in (r"ipc call (\w+) (\w+)", r"qs_ipc (\w+) (\w+)", r"\bQS (\w+) (\w+)", r"\.\.\" (\w+) (\w+)"):
        for m in re.finditer(patron, t):
            if (m.group(1), m.group(2)) == ("ipc", "call"): continue      # «$QS ipc call "$@"»: the generic wrapper
            usos.append((os.path.relpath(f, R), m.group(1), m.group(2)))

# Un singleton con IpcHandler solo existe si algo lo usa: tiene que nombrarse en el arranque de shell.qml
arranque = re.search(r"Component\.onCompleted:\s*\{?\s*\[([^\]]*)\]", open(f"{R}/shell/shell.qml", encoding="utf-8").read())
nombrados = set(re.findall(r"\b([A-Z]\w*)", arranque.group(1))) if arranque else set()
sin_crear = []
for f in glob.glob(f"{R}/shell/servicios/*.qml") + glob.glob(f"{R}/shell/nucleo/*.qml"):
    t = open(f, encoding="utf-8").read()
    if "pragma Singleton" in t and "IpcHandler" in t:
        n = os.path.basename(f)[:-4]
        if n not in nombrados:
            sin_crear.append(n); print(f"✘ shell.qml: el servicio {n} tiene órdenes IPC pero no se crea al arrancar (añádelo a Component.onCompleted)")
    # lo mismo con los que vigilan algo desde el principio (wl-paste --watch: el portapapeles no guardaba nada hasta abrir Super+V)
    if "pragma Singleton" in t and "--watch" in t:
        n = os.path.basename(f)[:-4]
        if n not in nombrados and n not in sin_crear:
            sin_crear.append(n); print(f"✘ shell.qml: el servicio {n} vigila desde el arranque pero no se crea al arrancar (añádelo a Component.onCompleted)")

malos = sorted({(f, d, fn) for f, d, fn in usos if d not in destinos or fn not in destinos[d]})
for f, d, fn in malos:
    print(f"✘ {f}: «{d} {fn}» no existe en ningún IpcHandler")
print(f"{'✔' if not malos else '✘'} {len(set((d, fn) for _, d, fn in usos))} órdenes IPC distintas, {len(destinos)} destinos en el shell")
sys.exit(1 if malos or sin_crear else 0)
