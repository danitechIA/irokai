#!/usr/bin/env python3
"""Todos los paneles con TODAS sus formas, la barra con todas sus formas y el dock en cada posición, con el ratón de
verdad: pone la forma (rapidosCara, hoyCara…, barraCara, dockPosicion) y lanza dev/probar-clics.py, que pulsa cada
cosa pulsable y comprueba que hace algo (estado, ventana, panel o cambio en pantalla) sin errores. Para «Música» pone
un reproductor de prueba (dev/mpris-falso.py). Al acabar, o si se para a medias, tus ajustes vuelven.
Uso: dev/probar-paneles.py [paneles|barra|dock|<nombre>] [--salida carpeta]   (en el escritorio 9; mueve tu ratón)"""
import atexit, json, os, re, shutil, signal, subprocess, sys, time

D = os.path.dirname(os.path.abspath(__file__))
A = sys.argv[1:]
SALIDA = A[A.index("--salida") + 1] if "--salida" in A else "/tmp/probar-paneles"
QUE = next((a for i, a in enumerate(A) if not a.startswith("--") and (i == 0 or A[i - 1] != "--salida")), "todo")
os.makedirs(SALIDA, exist_ok=True)
AJ = os.path.expanduser("~/.config/irokai/shell.json")


def ops(k):
    """Las opciones de un ajuste, leídas del esquema."""
    t = open(os.path.join(D, "../shell/nucleo/Esquema.js")).read()
    m = re.search(r'\{ k: "' + k + r'",.*?ops: \[(.*?)\] \}', t, re.S)
    return re.findall(r'\[("[^"]*"|true|false), "', m.group(1)) and [json.loads(v) for v in re.findall(r'\[("[^"]*"|true|false), "', m.group(1))]


PANELES = [("rapidos", "rapidosCara"), ("hoy", "hoyCara"), ("clima", "climaCara"), ("lanzador", "lanzadorCara"), ("sesion", "sesionCara"),
           ("musica", "musicaCara"), ("sistema", "sistemaCara"), ("cambiador", "cambiadorModo"), ("notificaciones", None), ("fondos", None),
           ("vista", None), ("atajos", None), ("rueda", None), ("letras", None), ("captura", None), ("anotar", None)]
# cosas que no se pulsan en esta prueba (redes y dispositivos reales: conectarse a otra wifi o desemparejar el ratón)
SIN = {"rapidos": r"^(?!Wi-Fi$|Bluetooth$).*(red|wifi|5G|dispositivo|auricular|ratón|teclado|MX|Buds)"}


def qs(*a):
    return subprocess.run(["qs", "-c", "irokai", "ipc", "call", *a], capture_output=True, text=True, timeout=15).stdout.strip()


copia = os.path.join(SALIDA, "shell.copia.json"); shutil.copy(AJ, copia)
fin = []
reproductor = []
def devolver():
    if fin: return
    fin.append(1); qs("panel", "cerrar")
    for p in reproductor: p.terminate()
    shutil.copy(copia, AJ + ".t"); os.replace(AJ + ".t", AJ); print("(ajustes devueltos)", flush=True)
atexit.register(devolver); signal.signal(signal.SIGTERM, lambda *a: sys.exit(1))

resumen = []
def correr(nombre, args, k=None, v=None):
    if k: print(qs("ajuste", "poner", k, json.dumps(v)) and "", end=""); time.sleep(2)
    etiqueta = f"{nombre}" + (f" [{k}={v}]" if k else "")
    r = subprocess.run([sys.executable, os.path.join(D, "probar-clics.py"), *args, "--salida", os.path.join(SALIDA, re.sub(r"\W+", "_", etiqueta))]
                       + (["--sin", SIN[nombre]] if nombre in SIN else []), capture_output=True, text=True, timeout=1800)
    lineas = r.stdout.splitlines()
    mal = [l for l in lineas if l.startswith("✘")]
    tot = next((l for l in lineas if l.startswith("════")), "sin resumen: " + (r.stderr.strip().splitlines() or ["?"])[-1])
    print(f"── {etiqueta}: {tot}", flush=True)
    for l in mal: print("   " + l[:330], flush=True)
    resumen.append({"que": etiqueta, "total": tot, "mal": mal})
    json.dump(resumen, open(os.path.join(SALIDA, "paneles.json"), "w"), indent=1, ensure_ascii=False)


if QUE in ("todo", "paneles") or any(QUE == p for p, _ in PANELES):
    for p, k in PANELES:
        if QUE not in ("todo", "paneles") and QUE != p: continue
        if p == "musica" and not reproductor:
            reproductor.append(subprocess.Popen([sys.executable, os.path.join(D, "mpris-falso.py")], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)); time.sleep(2)
        for v in (ops(k) if k else [None]):
            correr(p, ["panel", p], k, v)
        shutil.copy(copia, AJ + ".t"); os.replace(AJ + ".t", AJ); time.sleep(2)
if QUE in ("todo", "barra"):
    for v in ops("barraCara"):
        correr("barra", ["barra"], "barraCara", v)
    qs("ajuste", "poner", "barraCara", '"menus"')
    for v in ("abajo", "izquierda", "derecha"):
        correr("barra", ["barra"], "barraPosicion", v)
    shutil.copy(copia, AJ + ".t"); os.replace(AJ + ".t", AJ); time.sleep(2)
if QUE in ("todo", "dock"):
    qs("ajuste", "poner", "dockVisible", "true")
    for v in ops("dockPosicion"):
        correr("dock", ["dock"], "dockPosicion", v)
print("\n════ " + " · ".join(f"{r['que']}: {len(r['mal'])} mal" for r in resumen if r["mal"]) or "════ todo bien", flush=True)
