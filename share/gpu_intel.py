#!/usr/bin/env python3
"""Uso REAL de la GPU Intel para el monitor de Irokai: % de su POTENCIA, no solo % de tiempo ocupada.
El «busy» del motor 3D engaña: el driver la deja a 350-800 MHz (de 1450) a propósito para ahorrar,
así que sale «90 %» con media potencia libre. Aquí: ocupación × frecuencia mientras trabaja / máxima. Lee «intel_gpu_top -J» y deja el último valor en ~/.cache/irokai/gpu-intel.
Necesita intel_gpu_top con permiso cap_perfmon (lo pone el instalador)."""
import json
import os
import subprocess

def maxima():
    for c in sorted(os.listdir("/sys/class/drm")):
        f = f"/sys/class/drm/{c}/gt_RP0_freq_mhz"
        if os.path.exists(f):
            return float(open(f).read())
    return 0.0
FMAX = maxima()

SALIDA = os.path.expanduser("~/.cache/irokai/gpu-intel")
os.makedirs(os.path.dirname(SALIDA), exist_ok=True)
# setpriv --pdeathsig: si muere este script (el escritorio deja de pedir la GPU), intel_gpu_top muere con él
ORDEN = ["intel_gpu_top", "-J", "-s", "1000"]
if os.path.exists("/usr/bin/setpriv"):
    ORDEN = ["setpriv", "--pdeathsig", "TERM"] + ORDEN
p = subprocess.Popen(ORDEN, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True)
buf, prof = [], 0
for linea in p.stdout:          # por líneas (antes carácter a carácter: ~1000 lecturas por segundo)
    if prof == 0 and "{" not in linea:
        continue                # «[» o separadores entre muestras
    buf.append(linea); prof += linea.count("{") - linea.count("}")
    if prof == 0:
            try:
                d = json.loads("".join(buf).strip().rstrip(","))
                v = d["engines"]["Render/3D"]["busy"]
                rc6 = d.get("rc6", {}).get("value", 0.0)
                f = d.get("frequency", {}).get("actual", 0.0)
                if FMAX and rc6 < 99.5:   # frecuencia media solo del tiempo despierta
                    v = v * min(1.0, f / (1 - rc6 / 100) / FMAX)
                tmp = SALIDA + ".tmp"
                open(tmp, "w").write(f"{v:.1f}\n")
                os.replace(tmp, SALIDA)
            except Exception:
                pass
            buf = []
