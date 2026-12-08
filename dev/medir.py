#!/usr/bin/env python3
"""medir.py <segundos> <etiqueta> -- <comando…>: lanza el comando y mide CPU total (media/pico, muestras de 0,5 s),
GPU Intel (archivo de gpu_intel.py) y estado de la NVIDIA. Corta si la CPU pasa del 50 % 3 muestras seguidas."""
import os, subprocess, sys, time
seg, etiqueta = float(sys.argv[1]), sys.argv[2]; cmd = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
def cpu():
    v = list(map(int, open("/proc/stat").readline().split()[1:])); return sum(v), v[3] + v[4]
def gpu():
    try: return float(open(os.path.expanduser("~/.cache/irokai/gpu-intel")).read().split()[0])
    except Exception: return None
nv = "/sys/bus/pci/devices/0000:01:00.0/power/runtime_status"
t0, i0 = cpu(); cs, gs, nvs, altos = [], [], set(), 0
if cmd: p = subprocess.Popen(cmd, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
fin = time.time() + seg
while time.time() < fin:
    time.sleep(0.5); t, i = cpu(); c = 100 * (1 - (i - i0) / max(1, t - t0)); t0, i0 = t, i
    cs.append(c); g = gpu(); g is not None and gs.append(g); nvs.add(open(nv).read().strip())
    altos = altos + 1 if c > 50 else 0
    if altos >= 3: print(f"{etiqueta:34} CORTADO: CPU {c:.0f} %"); sys.exit(2)
media = sum(cs) / len(cs)
print(f"{etiqueta:34} CPU media {media:4.1f} %  pico {max(cs):4.1f} %  │ GPU Intel media {sum(gs)/max(1,len(gs)):4.0f} %  pico {max(gs or [0]):4.0f} %  │ NVIDIA {'/'.join(sorted(nvs))}")
