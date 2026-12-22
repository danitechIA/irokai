#!/usr/bin/env python3
"""色界 Irokai · what it asks the compositor directly, speaking Wayland by hand (no extra program needed).

    wayland_directo.py pantallas on|off    turns the displays off or on with zwlr_output_power_management_v1 (labwc, Wayfire, river…;
                                           Hyprland, niri and sway have their own command). Exit code 2: this compositor can't
    wayland_directo.py sin-copia           exit code 0 if copying the screen would bring Quickshell down (see CopiaPantalla.qml)"""
import os, socket, struct, sys

u = lambda *v: struct.pack("=" + "I" * len(v), *v)
G = "zwlr_output_power_manager_v1"


def texto(t):
    b = t.encode() + b"\0"
    return u(len(b)) + b + b"\0" * (-len(b) % 4)


class Wayland:
    def __init__(self):
        w = os.environ.get("WAYLAND_DISPLAY") or "wayland-0"
        self.s = socket.socket(socket.AF_UNIX); self.s.settimeout(3)
        self.s.connect(w if w.startswith("/") else os.path.join(os.environ["XDG_RUNTIME_DIR"], w)); self.b = b""

    def pide(self, obj, op, cuerpo=b""):
        self.s.sendall(u(obj, (len(cuerpo) + 8) << 16 | op) + cuerpo)

    def hasta(self, vuelta):
        """Everything that arrives until the sync callback "vuelta" answers: [(object, event, body)…]"""
        self.pide(1, 0, u(vuelta)); r = []
        while True:
            while len(self.b) >= 8:
                obj, x = struct.unpack("=II", self.b[:8]); n = x >> 16
                if len(self.b) < n: break
                c, self.b = self.b[8:n], self.b[n:]
                if obj == vuelta: return r
                if obj == 1 and x & 0xFFFF == 0: raise OSError("protocol error")
                r.append((obj, x & 0xFFFF, c))
            t = self.s.recv(65536)
            if not t: raise OSError("closed")
            self.b += t


def main(a):
    if a not in (["pantallas", "on"], ["pantallas", "off"], ["sin-copia"]):
        raise SystemExit("Uso: wayland_directo.py pantallas on|off | sin-copia")
    try:
        w = Wayland(); w.pide(1, 1, u(2)); gestor, salidas, dmabuf = None, [], 0
        for obj, ev, c in w.hasta(3):
            if obj == 2 and ev == 0:
                nombre, n = struct.unpack("=II", c[:8]); que = c[8:8 + n - 1].decode()
                if que == G: gestor = nombre
                elif que == "wl_output": salidas.append(nombre)
                elif que == "zwp_linux_dmabuf_v1": dmabuf = struct.unpack("=I", c[-4:])[0]
        if a == ["sin-copia"]:
            return 0 if 0 < dmabuf < 4 else 1
        if gestor is None:
            return 2
        w.pide(2, 0, u(gestor) + texto(G) + u(1, 4))
        for i, s in enumerate(salidas):
            o, p = 5 + i * 2, 6 + i * 2
            w.pide(2, 0, u(s) + texto("wl_output") + u(1, o)); w.pide(4, 0, u(p, o)); w.pide(p, 0, u(1 if a[1] == "on" else 0))
        w.hasta(5 + len(salidas) * 2)
    except (OSError, KeyError):
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
