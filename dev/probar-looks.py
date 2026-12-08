#!/usr/bin/env python3
"""Cada look (Centro → Diseño, también los «Parecido a…») con cada panel abierto: pone el look, abre uno a uno los
paneles (rápidos, hoy, tiempo, lanzador, apagar, música, sistema, avisos, fondos, centro, vista, cambiador), hace una
captura pequeña y mira el registro del escritorio. Al acabar (o si se para a medias) devuelve tus ajustes.
Uso: dev/probar-looks.py [filtro de id] [--salida carpeta]   (en el escritorio 9; ~30 s por look)"""
import atexit, json, os, re, shutil, signal, subprocess, sys, time

A = sys.argv[1:]
SALIDA = A[A.index("--salida") + 1] if "--salida" in A else "/tmp/probar-looks"
FILTRO = next((a for i, a in enumerate(A) if not a.startswith("--") and (i == 0 or A[i - 1] != "--salida")), "")
PANTALLA = os.environ.get("IROKAI_SALIDA_PANTALLA", "HDMI-A-1")
HOME = os.path.expanduser("~"); AJ = HOME + "/.config/irokai/shell.json"
PANELES = [("rapidos", ""), ("hoy", ""), ("clima", ""), ("lanzador", ""), ("sesion", ""), ("musica", ""), ("sistema", ""),
           ("notificaciones", ""), ("fondos", ""), ("centro", "diseno"), ("vista", ""), ("cambiador", "")]
os.makedirs(SALIDA, exist_ok=True)
RUIDO = re.compile(r"built against|ShaderEffect|\.face|QFont::|propagateSizeHints")


def qs(*a, t=15):
    return subprocess.run(["qs", "-c", "irokai", "ipc", "call", *a], capture_output=True, text=True, timeout=t).stdout.strip()


def registro():
    return subprocess.run(["qs", "log", "-c", "irokai"], capture_output=True, text=True, timeout=20).stdout.splitlines()


def foto(nombre, escala="0.4"):
    subprocess.run(["grim", "-s", escala, "-o", PANTALLA, os.path.join(SALIDA, nombre + ".png")], capture_output=True)


copia = os.path.join(SALIDA, "shell.copia.json"); shutil.copy(AJ, copia)
hecho = []
def devolver():
    if hecho: return
    hecho.append(1); qs("panel", "cerrar")
    shutil.copy(copia, AJ + ".t"); os.replace(AJ + ".t", AJ); print("(ajustes devueltos)", flush=True)
atexit.register(devolver); signal.signal(signal.SIGTERM, lambda *a: sys.exit(1))

looks = re.findall(r'^    \["([\w-]+)", "([^"]+)"', open(os.path.join(os.path.dirname(__file__), "../shell/nucleo/Looks.js")).read(), re.M)
res = {}
for lid, nombre in looks:
    if FILTRO and FILTRO not in lid: continue
    n0 = len(registro()); fallos = []
    r = qs("ajuste", "look", lid)
    if r != "ok": fallos.append(f"look → {r}")
    time.sleep(3); foto(f"{lid}__escritorio", "0.5")
    for p, arg in PANELES:
        r = qs("panel", "abrir", p, arg)
        if r.startswith("error"): fallos.append(f"{p}: {r}"); continue
        time.sleep(2.2); foto(f"{lid}__{p}")
        if qs("panel", "estado") != p: fallos.append(f"{p}: no quedó abierto")
        qs("panel", "cerrar"); time.sleep(0.8)
    errs = [l for l in registro()[n0:] if re.search(r"WARN|ERROR|TypeError|ReferenceError", l) and not RUIDO.search(l)]
    fallos += [e[-220:] for e in errs]
    res[lid] = fallos
    print(("✘ " if fallos else "✔ ") + f"{lid} ({nombre})" + ("".join("\n    " + f for f in fallos[:8]) if fallos else ""), flush=True)
json.dump(res, open(os.path.join(SALIDA, "looks.json"), "w"), indent=1, ensure_ascii=False)
print(f"\n════ Looks: {sum(1 for v in res.values() if not v)} bien · {sum(1 for v in res.values() if v)} con fallos ════")
