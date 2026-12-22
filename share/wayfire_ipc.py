#!/usr/bin/env python3
"""色界 Irokai · Wayfire's IPC ($WAYFIRE_SOCKET) for the shell (shell/compositor/MotorWayfire.qml).

QML can't speak it by itself: each message carries a 4-byte length in front. This prints one JSON line with the whole
scene every time something changes, and sends whatever arrives on stdin ({"method": …, "data": {…}}, one per line).
Exit code 3: this Wayfire doesn't have the "ipc" and "ipc-rules" plugins on (the shell then uses the generic engine)."""
import json, os, selectors, socket, struct, sys, time

HACEN_FALTA = {"window-rules/list-views", "window-rules/list-outputs", "window-rules/events/watch", "vswitch/set-workspace"}
CAMPOS = ("id", "title", "app-id", "geometry", "output-id", "fullscreen", "minimized", "sticky", "activated")
# title: terminals with a spinner; geometry: dragging a window sends one per frame. The rest is shown at once.
ESPERA = {"view-title-changed": 0.5, "view-geometry-changed": 0.2}


class Wayfire:
    def __init__(self, ruta):
        self.s = socket.socket(socket.AF_UNIX); self.s.settimeout(5); self.s.connect(ruta)
        self.b = b""; self.avisos = []

    def trozo(self):
        t = self.s.recv(65536)
        if not t:
            raise EOFError
        self.b += t

    def mensaje(self):
        """The next complete message already received, or None."""
        if len(self.b) < 4:
            return None
        n = struct.unpack("<I", self.b[:4])[0]
        if len(self.b) < 4 + n:
            return None
        m, self.b = self.b[4:4 + n], self.b[4 + n:]
        return json.loads(m)

    def pide(self, metodo, **datos):
        b = json.dumps({"method": metodo, "data": datos}).encode()
        self.s.sendall(struct.pack("<I", len(b)) + b)
        while True:
            m = self.mensaje()
            if m is None:
                self.trozo()
            elif isinstance(m, dict) and "event" in m:      # events may arrive before the answer
                self.avisos.append(m)
            else:
                return m


def escena(w):
    vistas = [{k: v.get(k) for k in CAMPOS} for v in w.pide("window-rules/list-views") if v.get("role") == "toplevel" and v.get("mapped")]
    foco = w.pide("window-rules/get-focused-output").get("info") or {}
    return {"salidas": w.pide("window-rules/list-outputs"), "vistas": sorted(vistas, key=lambda v: v["id"]), "foco": foco.get("id"),
            "teclado": w.pide("wayfire/get-keyboard-state") or {}}


def main():
    try:
        w = Wayfire(os.environ.get("WAYFIRE_SOCKET") or "/no")
        if not HACEN_FALTA <= set(w.pide("list-methods").get("methods", [])):
            return 3
    except (OSError, EOFError, ValueError):
        return 3
    w.pide("window-rules/events/watch")
    ojo = selectors.DefaultSelector(); ojo.register(w.s, selectors.EVENT_READ); ojo.register(0, selectors.EVENT_READ)
    entrada, antes, toca = b"", "", 0.0                     # toca: when to look again (None = nothing pending)
    while True:
        for k, _ in ojo.select(None if toca is None else max(0, toca - time.monotonic())):
            if k.fileobj == 0:
                t = os.read(0, 65536)
                if not t:
                    return 0                                # the shell is gone
                *lineas, entrada = (entrada + t).split(b"\n")
                for l in lineas:
                    try:
                        o = json.loads(l); r = w.pide(o["method"], **o.get("data", {}))
                    except (ValueError, KeyError, TypeError):
                        continue
                    if isinstance(r, dict) and r.get("error"):
                        print(f"wayfire: {o['method']}: {r['error']}", file=sys.stderr, flush=True)
                    toca = time.monotonic() + 0.015
            else:
                w.trozo()
        while (m := w.mensaje()) is not None:
            w.avisos.append(m)
        for m in w.avisos:
            t = time.monotonic() + ESPERA.get(m.get("event"), 0.015)
            toca = t if toca is None else min(toca, t)
        w.avisos.clear()
        if toca is not None and time.monotonic() >= toca:
            toca = None
            l = json.dumps(escena(w), ensure_ascii=False)
            if l != antes:
                print(l, flush=True); antes = l


if __name__ == "__main__":
    try:
        sys.exit(main())
    except (EOFError, OSError, KeyboardInterrupt):
        sys.exit(1)
