#!/usr/bin/env python3
"""Fluidez de un panel de Irokai Shell al hacer scroll con la rueda de verdad (ydotool), en el escritorio real.
Abre el panel, pone el ratón sobre su centro (o en x,y relativos a la pantalla), mueve la rueda como una mano (un paso
cada ~40 ms durante unos segundos, hacia abajo y luego hacia arriba) y cuenta los fotogramas que pinta el panel
(IPC pruebaUI medir / fps: frameSwapped de su ventana). Con una pantalla de 144 Hz lo fluido es ~144 fps y ningún
fotograma de más de ~25 ms; la mediana dice el ritmo y el «peor» los tirones.
Uso: dev/fps.py <panel> [argumento] [--en X,Y] [--segundos S]   (necesita ydotoold: systemctl --user start ydotool)"""
import json, subprocess, sys, time

A = sys.argv[1:]
SEG = float(A[A.index("--segundos") + 1]) if "--segundos" in A else 3.0
EN = A[A.index("--en") + 1] if "--en" in A else ""
pos = [a for i, a in enumerate(A) if not a.startswith("--") and (i == 0 or A[i - 1] not in ("--segundos", "--en"))]
PANEL, ARG = pos[0], (pos[1] if len(pos) > 1 else "")


def sh(*c):
    return subprocess.run(list(c), capture_output=True, text=True).stdout.strip()


def qs(*a):
    return sh("qs", "-c", "irokai", "ipc", "call", *a)


def mover(x, y):
    cx, cy = map(int, sh("hyprctl", "cursorpos").replace(",", " ").split())
    sh("ydotool", "mousemove", "-x", str(x - cx), "-y", str(y - cy)); time.sleep(0.4)


def rueda(sentido, seg):
    fin = time.time() + seg
    while time.time() < fin:
        sh("ydotool", "mousemove", "-w", "--", "0", str(sentido)); time.sleep(0.04)


def main():
    m = next(x for x in json.loads(sh("hyprctl", "monitors", "-j")) if x["focused"])
    if EN: x, y = (int(v) for v in EN.split(","))
    else: x, y = m["width"] // 2 + 120, m["height"] // 2
    qs("panel", "abrir", PANEL, ARG); time.sleep(1.2)
    mover(m["x"] + x, m["y"] + y)
    res = {}
    for nombre, f in (("quieto", lambda: time.sleep(1.5)), ("rueda abajo", lambda: rueda(-1, SEG)), ("rueda arriba", lambda: rueda(1, SEG))):
        qs("pruebaUI", "medir", "true"); f(); r = json.loads(qs("pruebaUI", "fps")); qs("pruebaUI", "medir", "false")
        res[nombre] = r
        print(f"{PANEL} {ARG:10} {nombre:13} {r['fps']:4} fps · {r['fotogramas']:4} fotogramas en {r['segundos']:.1f} s · mediana {r['mediana_ms']} ms · "
              f"p95 {r['p95_ms']} ms · peor {r['peor_ms']} ms · tirones (>25 ms) {r['saltos_mas_25ms']}", flush=True)
    qs("panel", "cerrar")
    return res


if __name__ == "__main__":
    main()
