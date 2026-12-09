#!/usr/bin/env python3
"""REAL Intel GPU usage for Irokai's monitor: % of its POWER, not just % of time busy.
The 3D engine's "busy" figure is misleading: the driver deliberately keeps it at 350-800 MHz (out of 1450) to save
power, so it reads "90 %" with half the power still free. Here: busy × frequency while working / max. Reads
"intel_gpu_top -J" and leaves the latest value in ~/.cache/irokai/gpu-intel.
Needs intel_gpu_top with the cap_perfmon capability (set by the installer)."""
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
# setpriv --pdeathsig: if this script dies (the desktop stops asking for the GPU), intel_gpu_top dies with it
ORDEN = ["intel_gpu_top", "-J", "-s", "1000"]
if os.path.exists("/usr/bin/setpriv"):
    ORDEN = ["setpriv", "--pdeathsig", "TERM"] + ORDEN
p = subprocess.Popen(ORDEN, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True)
buf, prof = [], 0
for linea in p.stdout:          # line by line (character by character meant ~1000 reads per second)
    if prof == 0 and "{" not in linea:
        continue                # "[" or separators between samples
    buf.append(linea); prof += linea.count("{") - linea.count("}")
    if prof == 0:
            try:
                d = json.loads("".join(buf).strip().rstrip(","))
                v = d["engines"]["Render/3D"]["busy"]
                rc6 = d.get("rc6", {}).get("value", 0.0)
                f = d.get("frequency", {}).get("actual", 0.0)
                if FMAX and rc6 < 99.5:   # average frequency over awake time only
                    v = v * min(1.0, f / (1 - rc6 / 100) / FMAX)
                tmp = SALIDA + ".tmp"
                open(tmp, "w").write(f"{v:.1f}\n")
                os.replace(tmp, SALIDA)
            except Exception:
                pass
            buf = []
