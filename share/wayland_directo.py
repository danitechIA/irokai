#!/usr/bin/env python3
"""色界 Irokai · what it asks the compositor directly, speaking Wayland by hand (no extra program needed).

    wayland_directo.py pantallas on|off    turns the displays off or on with zwlr_output_power_management_v1 (labwc, Wayfire, river…;
                                           Hyprland, niri and sway have their own command). Exit code 2: this compositor can't
    wayland_directo.py espacios            the workspaces (ext-workspace-v1: labwc, COSMIC…) for a Quickshell without WindowManager (Fedora's):
                                           a JSON line {display: [{clave, name, activo, urgente}]} at each change; a "clave" on stdin goes there
    wayland_directo.py sin-copia           exit code 0 if copying the screen would bring Quickshell down (see CopiaPantalla.qml)"""
import json, os, re, select, socket, struct, subprocess, sys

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
            while m := self.mensaje():
                if m[0] == vuelta: return r
                r.append(m)
            self.lee()

    def mensaje(self):
        """The next complete message already received: (object, event, body), or None"""
        if len(self.b) < 8: return None
        obj, x = struct.unpack("=II", self.b[:8]); n = x >> 16
        if len(self.b) < n: return None
        c, self.b = self.b[8:n], self.b[n:]
        if obj == 1 and x & 0xFFFF == 0: raise OSError("protocol error")
        return obj, x & 0xFFFF, c

    def lee(self):
        t = self.s.recv(65536)
        if not t: raise OSError("closed")
        self.b += t


def cadena(c): return c[4:4 + struct.unpack("=I", c[:4])[0] - 1].decode("utf-8", "replace")


def espacios(w, gestor, salidas):
    """salidas: [(name in the registry, version)]. Runs until the compositor or the desktop goes away."""
    num = lambda c: struct.unpack("=I", c[:4])[0]
    pant, grupos, espac, orden = {}, {}, {}, b""
    for i, (n, v) in enumerate(salidas): w.pide(2, 0, u(n) + texto("wl_output") + u(min(v, 4), 4 + i)); pant[4 + i] = ""
    gest = 4 + len(salidas)      # (new ids have to be consecutive)
    w.pide(2, 0, u(gestor) + texto("ext_workspace_manager_v1") + u(1, gest))
    w.s.settimeout(None); dicho, listo = None, False
    while True:
        while m := w.mensaje():
            o, ev, c = m
            if o == gest and ev == 0: grupos[num(c)] = {"p": [], "e": []}
            elif o == gest and ev == 1: espac[num(c)] = {"id": "", "name": "", "estado": 0}
            elif o == gest and ev == 3: return 0
            elif o in pant and ev == 4: pant[o] = cadena(c)
            elif o in grupos and 1 <= ev <= 4:
                l = grupos[o]["p" if ev < 3 else "e"]; x = num(c)
                if ev % 2: l.append(x)
                elif x in l: l.remove(x)
            elif o in grupos and ev == 5: del grupos[o]; w.pide(o, 1)
            elif o in espac and ev in (0, 1): espac[o]["id" if ev == 0 else "name"] = cadena(c)
            elif o in espac and ev == 3: espac[o]["estado"] = num(c)
            elif o in espac and ev == 5:
                del espac[o]; w.pide(o, 0)
                for g in grupos.values(): g["e"] = [x for x in g["e"] if x != o]
            listo = listo or (o == gest and ev == 2)
            if listo and ((o == gest and ev == 2) or (o in pant and ev == 4)):
                r = {pant[p]: [{"clave": str(x), "name": espac[x]["name"], "activo": bool(espac[x]["estado"] & 1), "urgente": bool(espac[x]["estado"] & 2)}
                               for x in g["e"] if x in espac and not espac[x]["estado"] & 4] for g in grupos.values() for p in g["p"] if pant.get(p)}
                if r != dicho: dicho = r; print(json.dumps(r), flush=True)
        hay = select.select([w.s, 0], [], [])[0]
        if w.s in hay: w.lee()
        if 0 in hay:
            t = os.read(0, 4096)
            if not t: return 0
            *lineas, orden = (orden + t).split(b"\n")
            for l in lineas:
                if l.isdigit() and int(l) in espac: w.pide(int(l), 1); w.pide(gest, 0)


def quickshell_viejo():
    """Before 0.3, copying with wlr-screencopy binds the display a second time, and Qt takes that one for its own as soon as a window
    enters it: a crash with every panel (Fedora 44, in Wayfire and niri). With ext-image-copy-capture it doesn't happen."""
    try: v = re.search(r"(\d+)\.(\d+)", subprocess.run(["qs", "--version"], capture_output=True, text=True, timeout=5).stdout)
    except (OSError, subprocess.TimeoutExpired): return False
    return bool(v) and (int(v[1]), int(v[2])) < (0, 3)


def main(a):
    if a not in (["pantallas", "on"], ["pantallas", "off"], ["sin-copia"], ["espacios"]):
        raise SystemExit("Uso: wayland_directo.py pantallas on|off | espacios | sin-copia")
    try:
        w = Wayland(); w.pide(1, 1, u(2)); gestor, salidas, dmabuf, espa, moderna = None, [], 0, None, False
        for obj, ev, c in w.hasta(3):
            if obj == 2 and ev == 0:
                nombre, n = struct.unpack("=II", c[:8]); que = c[8:8 + n - 1].decode()
                if que == G: gestor = nombre
                elif que == "wl_output": salidas.append((nombre, struct.unpack("=I", c[-4:])[0]))
                elif que == "ext_workspace_manager_v1": espa = nombre
                elif que == "ext_image_copy_capture_manager_v1": moderna = True
                elif que == "zwp_linux_dmabuf_v1": dmabuf = struct.unpack("=I", c[-4:])[0]
        if a == ["sin-copia"]:
            return 0 if 0 < dmabuf < 4 or (not moderna and quickshell_viejo()) else 1
        if a == ["espacios"]:
            return 2 if espa is None else espacios(w, espa, salidas)
        if gestor is None:
            return 2
        w.pide(2, 0, u(gestor) + texto(G) + u(1, 4))
        for i, (s, _) in enumerate(salidas):
            o, p = 5 + i * 2, 6 + i * 2
            w.pide(2, 0, u(s) + texto("wl_output") + u(1, o)); w.pide(4, 0, u(p, o)); w.pide(p, 0, u(1 if a[1] == "on" else 0))
        w.hasta(5 + len(salidas) * 2)
    except (OSError, KeyError):
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
