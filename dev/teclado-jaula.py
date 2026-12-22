#!/usr/bin/env python3
"""Virtual keyboard for the test cage (dev/probar-compositor.sh): presses shortcuts as a real keyboard would.

    teclado-jaula.py super+space ctrl+shift+Escape super+alt+c …

wtype makes up a keymap whose key codes match no real keyboard, and Wayfire's shortcuts go by code: there they never fired.
This one uses the usual map (us; COMP_TECLADO=es) and the real codes. Speaks zwp_virtual_keyboard_v1 by hand; it refuses to run outside the cage."""
import array, os, socket, struct, subprocess, sys, tempfile, time

run = os.environ.get("XDG_RUNTIME_DIR", "")
if os.environ.get("IROKAI_PRUEBAS") != "1" or not run.startswith("/tmp/"):
    sys.exit("teclado-jaula: solo dentro de la jaula de pruebas")
CODIGOS = {"escape": 1, "backspace": 14, "tab": 15, "return": 28, "space": 57, "grave": 41, "comma": 51, "period": 52, "print": 99,
           "up": 103, "left": 105, "right": 106, "down": 108, "delete": 111, "f1": 59,
           "XF86AudioMute": 113, "XF86AudioLowerVolume": 114, "XF86AudioRaiseVolume": 115, "XF86MonBrightnessDown": 224, "XF86MonBrightnessUp": 225}
for i, c in enumerate("1234567890"): CODIGOS[c] = 2 + i
for base, fila in ((16, "qwertyuiop"), (30, "asdfghjkl"), (44, "zxcvbnm")):
    for i, c in enumerate(fila): CODIGOS[c] = base + i
MODS = {"shift": (42, 1), "ctrl": (29, 4), "alt": (56, 8), "super": (125, 64)}      # (code, xkb mask)

s = socket.socket(socket.AF_UNIX); s.connect(os.path.join(run, os.environ["WAYLAND_DISPLAY"]))
u = lambda *v: struct.pack("=" + "I" * len(v), *(x & 0xFFFFFFFF for x in v))
ms = lambda: int(time.monotonic() * 1000)


def texto(t):
    b = t.encode() + b"\0"
    return u(len(b)) + b + b"\0" * (-len(b) % 4)


def pide(obj, op, cuerpo=b"", fd=None):
    b = u(obj, (len(cuerpo) + 8) << 16 | op) + cuerpo
    s.sendmsg([b], [(socket.SOL_SOCKET, socket.SCM_RIGHTS, array.array("i", [fd]))] if fd is not None else [])


def globales():
    r, buf = {}, b""
    while True:
        buf += s.recv(65536)
        while len(buf) >= 8:
            obj, x = struct.unpack("=II", buf[:8]); n = x >> 16
            if len(buf) < n: break
            c, buf = buf[8:n], buf[n:]
            if obj == 3: return r
            if obj == 2 and x & 0xFFFF == 0:
                nombre, largo = struct.unpack("=II", c[:8]); r.setdefault(c[8:8 + largo - 1].decode(), nombre)


pide(1, 1, u(2)); pide(1, 0, u(3))
G = "zwp_virtual_keyboard_manager_v1"; hay = globales()
if G not in hay: sys.exit("teclado-jaula: este compositor no admite teclados virtuales")
pide(2, 0, u(hay["wl_seat"]) + texto("wl_seat") + u(1, 4)); pide(2, 0, u(hay[G]) + texto(G) + u(1, 5)); pide(5, 0, u(4, 6))
mapa = subprocess.run(["xkbcli", "compile-keymap", "--layout", os.environ.get("COMP_TECLADO", "us")], capture_output=True, check=True).stdout + b"\0"
with tempfile.TemporaryFile() as f:
    f.write(mapa); f.flush(); pide(6, 0, u(1, len(mapa)), f.fileno())
time.sleep(0.25)                                   # the compositor takes in the new keyboard


def tecla(c, estado): pide(6, 1, u(ms(), c, estado)); time.sleep(0.02)


for combo in sys.argv[1:]:
    *mods, k = combo.split("+"); puestos = 0
    for m in mods: tecla(MODS[m][0], 1); puestos |= MODS[m][1]; pide(6, 2, u(puestos, 0, 0, 0))
    tecla(CODIGOS[k] if k in CODIGOS else CODIGOS[k.lower()], 1); time.sleep(0.05); tecla(CODIGOS[k] if k in CODIGOS else CODIGOS[k.lower()], 0)
    for m in reversed(mods): tecla(MODS[m][0], 0); puestos &= ~MODS[m][1]; pide(6, 2, u(puestos, 0, 0, 0))
    time.sleep(0.1)
time.sleep(0.15)
