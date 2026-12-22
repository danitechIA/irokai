#!/usr/bin/env python3
"""Virtual mouse for the test cage (dev/probar-compositor.sh): real clicks on the shell without a display or a mouse.

Reads orders from standard input, one line each:  "x y" moves · "clic" "derecho" "central" · "rueda N" (N>0 = down)
· "pulsa" / "suelta" (drag) · "espera S". Speaks zwlr_virtual_pointer_v1 by hand, so it needs no library.
It refuses to run outside the cage: on your real session it would move your mouse."""
import os, socket, struct, sys, time

run = os.environ.get("XDG_RUNTIME_DIR", "")
if os.environ.get("IROKAI_PRUEBAS") != "1" or not run.startswith("/tmp/"):
    sys.exit("raton-jaula: solo dentro de la jaula de pruebas")
ANCHO, ALTO = (int(x) for x in os.environ.get("COMP_TAM", "1920x1080").split("x"))
s = socket.socket(socket.AF_UNIX); s.connect(os.path.join(run, os.environ["WAYLAND_DISPLAY"]))
u = lambda *v: struct.pack("=" + "I" * len(v), *(x & 0xFFFFFFFF for x in v))


def texto(t):
    b = t.encode() + b"\0"
    return u(len(b)) + b + b"\0" * (-len(b) % 4)


def pide(obj, op, cuerpo=b""): s.sendall(u(obj, (len(cuerpo) + 8) << 16 | op) + cuerpo)


def globales():
    """name and version of every global, until the sync callback (object 3) answers"""
    r, buf = {}, b""
    while True:
        buf += s.recv(65536)
        while len(buf) >= 8:
            obj, x = struct.unpack("=II", buf[:8]); n = x >> 16
            if len(buf) < n: break
            c, buf = buf[8:n], buf[n:]
            if obj == 3: return r
            if obj == 2 and x & 0xFFFF == 0:
                nombre, largo = struct.unpack("=II", c[:8]); r[c[8:8 + largo - 1].decode()] = nombre


pide(1, 1, u(2)); pide(1, 0, u(3))
G = "zwlr_virtual_pointer_manager_v1"; hay = globales()
if G not in hay: sys.exit("raton-jaula: este compositor no admite ratones virtuales")
pide(2, 0, u(hay[G]) + texto(G) + u(1, 4)); pide(4, 0, u(0, 5))
ms = lambda: int(time.monotonic() * 1000)
marco = lambda: pide(5, 4)


def boton(b, estado): pide(5, 2, u(ms(), b, estado)); marco()


BOTON = {"clic": 0x110, "derecho": 0x111, "central": 0x112}
for linea in sys.stdin:
    o = linea.split()
    if not o: continue
    if o[0] in BOTON: boton(BOTON[o[0]], 1); time.sleep(0.06); boton(BOTON[o[0]], 0)
    elif o[0] == "pulsa": boton(0x110, 1)
    elif o[0] == "suelta": boton(0x110, 0)
    elif o[0] == "rueda":
        for _ in range(abs(int(o[1]))):
            d = 1 if int(o[1]) > 0 else -1
            pide(5, 5, u(0)); pide(5, 7, u(ms(), 0, d * 15 * 256, d)); marco(); time.sleep(0.05)
    elif o[0] == "espera": time.sleep(float(o[1]))
    else:
        x, y = int(o[0]), int(o[1])
        for dx in (-2, 0): pide(5, 1, u(ms(), max(0, x + dx), y, ANCHO, ALTO)); marco(); time.sleep(0.03)      # (two steps: some panels want real movement)
    time.sleep(0.03)
