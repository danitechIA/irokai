"""Irokai en otros compositores: la traducción de cada uno (con node), que nadie hable con Hyprland por su cuenta y que
el guion de pruebas no pueda tocar la sesión real."""
import re, shutil, subprocess, unittest
from pathlib import Path

RAIZ = Path(__file__).resolve().parents[3]


class Compositores(unittest.TestCase):
    @unittest.skipIf(shutil.which("node") is None, "sin node")
    def test_traducir(self):
        r = subprocess.run(["node", str(Path(__file__).with_name("compositores.js"))], capture_output=True, text=True, timeout=30)
        self.assertEqual(r.returncode, 0, r.stderr)

    def test_solo_el_motor_habla_con_hyprland(self):
        malos = [str(p.relative_to(RAIZ)) for p in (RAIZ / "shell").rglob("*.qml")
                 if p.name != "MotorHyprland.qml" and re.search(r"^import Quickshell\.Hyprland", p.read_text(encoding="utf-8"), re.M)]
        self.assertEqual(malos, [])

    def test_motores_completos(self):
        for m in ("Niri", "Sway", "Wayfire", "Generico"):
            t = (RAIZ / f"shell/compositor/Motor{m}.qml").read_text(encoding="utf-8")
            for f in ("monitorFor", "refrescar", "irEscritorio", "enfocar", "cerrar", "moverSinSeguir", "aPantalla", "pantallas", "siguienteTeclado"):
                self.assertIn(f"function {f}(", t, m)
            self.assertIn("string salir:", t, m)

    def test_wayfire_ipc(self):
        """El puente con Wayfire: entiende mensajes partidos y avisos en medio de una respuesta, y se va con el 3 si faltan sus piezas."""
        import json, os, socket, struct, tempfile, threading
        def servidor(ruta, metodos, visto):
            s = socket.socket(socket.AF_UNIX); s.bind(ruta); s.listen(1); self.addCleanup(s.close)
            def va():
                c, _ = s.accept(); b = b""
                def di(o):
                    m = json.dumps(o).encode(); m = struct.pack("<I", len(m)) + m
                    c.sendall(m[:3]); c.sendall(m[3:])
                while t := c.recv(4096):
                    b += t
                    while len(b) >= 4 and len(b) >= 4 + (n := struct.unpack("<I", b[:4])[0]):
                        o, b = json.loads(b[4:4 + n]), b[4 + n:]; visto.append(o["method"])
                        if o["method"].endswith("list-views"): di({"event": "view-focused"})
                        di({"list-methods": {"methods": metodos}, "window-rules/list-views": [{"id": 5, "title": "x", "role": "toplevel", "mapped": True}, {"id": 6, "role": "desktop-environment", "mapped": True}],
                            "window-rules/list-outputs": [{"id": 1, "name": "A"}], "window-rules/get-focused-output": {"info": {"id": 1}}}.get(o["method"], {"result": "ok"}))
            threading.Thread(target=va, daemon=True).start()
        todos = ["window-rules/list-views", "window-rules/list-outputs", "window-rules/events/watch", "vswitch/set-workspace"]
        with tempfile.TemporaryDirectory() as d:
            for nombre, metodos in (("si", todos), ("no", ["list-methods"])):
                visto = []; servidor(f"{d}/{nombre}", metodos, visto)
                p = subprocess.Popen(["python3", str(RAIZ / "share/wayfire_ipc.py")], stdin=subprocess.PIPE, stdout=subprocess.PIPE, text=True, env={**os.environ, "WAYFIRE_SOCKET": f"{d}/{nombre}"})
                if nombre == "no":
                    self.assertEqual(p.wait(5), 3); p.stdin.close(); p.stdout.close(); continue
                e = json.loads(p.stdout.readline()); self.assertEqual([v["id"] for v in e["vistas"]], [5]); self.assertEqual(e["foco"], 1)
                p.stdin.write('basura\n{"method": "window-rules/close-view", "data": {"id": 5}}\n'); p.stdin.close()      # y al irse el shell, se va
                self.assertEqual(p.wait(5), 0); p.stdout.close(); self.assertIn("window-rules/close-view", visto)
            r = subprocess.run(["python3", str(RAIZ / "share/wayfire_ipc.py")], env={**os.environ, "WAYFIRE_SOCKET": f"{d}/nada"}, stdin=subprocess.DEVNULL, timeout=5)
            self.assertEqual(r.returncode, 3)

    def test_solo_los_escritorios_que_hay(self):
        """labwc enseñaba cinco escritorios y tiene los que tenga: el 5 no llevaba a ningún sitio (22/12/2026)."""
        for m, si in (("Niri", True), ("Wayfire", True), ("Generico", True), ("Sway", False)):
            self.assertEqual("bool exactos: true" in (RAIZ / f"shell/compositor/Motor{m}.qml").read_text(encoding="utf-8"), si, m)
        for f in (RAIZ / "shell/modulos/barra").glob("*.qml"):
            self.assertNotRegex(f.read_text(encoding="utf-8"), r"Math\.max\(\d+, Hypr\.ultimo", f.name)

    def test_un_aviso_no_quita_el_teclado(self):
        """niri da el teclado a lo que aparece pidiéndolo: cada aviso lo quitaba a mitad de una frase (22/12/2026)."""
        for f in ("notificaciones/Emergentes", "widgets/Widgets"):
            t = (RAIZ / f"shell/modulos/{f}.qml").read_text(encoding="utf-8")
            self.assertRegex(t, r"tocado \? WlrKeyboardFocus\.OnDemand : WlrKeyboardFocus\.None", f); self.assertIn("if (!visible) tocado = false", t)

    def test_copiar_la_pantalla_solo_donde_se_puede(self):
        """Con solo existir, ScreencopyView cerraba el escritorio en niri sin gráfica (22/12/2026): se crea en un único sitio y al usarla."""
        usan = [f.name for f in (RAIZ / "shell").rglob("*.qml") if re.search(r"ScreencopyView\s*\{", f.read_text(encoding="utf-8"))]
        self.assertEqual(usan, ["CopiaPantalla.qml"])
        self.assertIn("wayland_directo.py\" sin-copia", (RAIZ / "bin/irokai").read_text(encoding="utf-8"))

    def test_wayland_directo(self):
        """Un compositor de mentira: dice bien si copiar tumbaría Quickshell y apaga cada pantalla con el protocolo estándar."""
        import os, socket, struct, tempfile, threading
        u = lambda *v: struct.pack("=" + "I" * len(v), *v)
        txt = lambda s: u(len(s) + 1) + s.encode() + b"\0" * (4 - len(s) % 4)
        def corre(globales, *a):
            pedidos = []
            with tempfile.TemporaryDirectory() as d, socket.socket(socket.AF_UNIX) as s:
                s.bind(f"{d}/w"); s.listen(1)
                def va():
                    c, _ = s.accept(); b = b""
                    with c:
                        while t := c.recv(4096):
                            b += t
                            while len(b) >= 8 and len(b) >= (n := struct.unpack("=II", b[:8])[1] >> 16):
                                obj, x = struct.unpack("=II", b[:8]); cuerpo, b = b[8:n], b[n:]; pedidos.append((obj, x & 0xFFFF, cuerpo))
                                if (obj, x & 0xFFFF) == (1, 1):
                                    for i, (g, v) in enumerate(globales): m = u(i + 1) + txt(g) + u(v); c.sendall(u(2, len(m) + 8 << 16) + m)
                                if (obj, x & 0xFFFF) == (1, 0): c.sendall(u(struct.unpack("=I", cuerpo)[0], 12 << 16) + u(0))
                h = threading.Thread(target=va, daemon=True); h.start()
                r = subprocess.run(["python3", str(RAIZ / "share/wayland_directo.py"), *a], env={**os.environ, "XDG_RUNTIME_DIR": d, "WAYLAND_DISPLAY": "w"}, timeout=5).returncode
                h.join(2)
            return r, pedidos
        for v, r in ((3, 0), (4, 1), (5, 1)): self.assertEqual(corre([("zwp_linux_dmabuf_v1", v)], "sin-copia")[0], r, v)
        # Fedora 44: Quickshell 0.2.1 se cae al copiar la pantalla si el compositor no tiene la forma nueva de hacerlo (Wayfire, niri)
        with tempfile.TemporaryDirectory() as b:
            antes = os.environ["PATH"]
            try:
                os.environ["PATH"] = b + ":" + antes
                for v, g, r in (("0.2.1", [], 0), ("0.2.1", [("ext_image_copy_capture_manager_v1", 1)], 1), ("0.3.2", [], 1)):
                    with open(b + "/qs", "w") as f: f.write(f"#!/bin/sh\necho quickshell {v}, revision abc\n")
                    os.chmod(b + "/qs", 0o755); self.assertEqual(corre([("zwp_linux_dmabuf_v1", 5)] + g, "sin-copia")[0], r, (v, g))
            finally: os.environ["PATH"] = antes
        self.assertEqual(corre([("wl_output", 4)], "sin-copia")[0], 1); self.assertEqual(corre([("wl_output", 4)], "pantallas", "off")[0], 2)
        r, p = corre([("wl_output", 4), ("zwlr_output_power_manager_v1", 1), ("wl_output", 4)], "pantallas", "off")
        self.assertEqual(r, 0); self.assertEqual([x for x in p if x[0] in (6, 8)], [(6, 0, u(0)), (8, 0, u(0))])

    def test_espacios_sin_wayland(self):
        """Dibujando fuera de pantalla, Quickshell aborta si se le preguntan los escritorios: test_fondo_fundido se colgaba en GitHub."""
        with open(__file__.rsplit("/dev/", 1)[0] + "/shell/compositor/EspaciosQuickshell.qml", encoding="utf-8") as f: t = f.read()
        self.assertLess(t.index("pluginName"), t.index("WindowManager.screenProjection"))

    def test_espacios_sin_windowmanager(self):
        """Fedora 44 trae Quickshell 0.2.1, sin WindowManager: el motor genérico entero no cargaba en labwc (ni ventanas ni escritorios)."""
        import json, os, socket, struct, tempfile
        c = RAIZ / "shell/compositor"
        self.assertEqual([f.name for f in c.glob("*.qml") if "import Quickshell.WindowManager" in f.read_text()], ["EspaciosQuickshell.qml"])
        self.assertIn('if (status === Loader.Error) source = "EspaciosDirecto.qml"', (c / "MotorGenerico.qml").read_text())
        u = lambda *v: struct.pack("=" + "I" * len(v), *v)
        txt = lambda s: u(len(s) + 1) + s.encode() + b"\0" * (4 - len(s) % 4)
        with tempfile.TemporaryDirectory() as d, socket.socket(socket.AF_UNIX) as s:
            s.bind(f"{d}/w"); s.listen(1); s.settimeout(5)
            p = subprocess.Popen(["python3", str(RAIZ / "share/wayland_directo.py"), "espacios"], env={**os.environ, "XDG_RUNTIME_DIR": d, "WAYLAND_DISPLAY": "w"},
                                 stdin=subprocess.PIPE, stdout=subprocess.PIPE, text=True)
            k, _ = s.accept(); k.settimeout(5); b = b""
            di = lambda o, e, m=b"": k.sendall(u(o, len(m) + 8 << 16 | e) + m)
            def pide():
                nonlocal b
                while len(b) < 8 or len(b) < struct.unpack("=II", b[:8])[1] >> 16: b += k.recv(4096)
                o, x = struct.unpack("=II", b[:8]); m, b = b[8:x >> 16], b[x >> 16:]; return o, x & 0xFFFF, m
            try:
                pide(); pide()                                                       # registry, sync
                di(2, 0, u(7) + txt("wl_output") + u(4)); di(2, 0, u(9) + txt("ext_workspace_manager_v1") + u(1)); di(3, 0, u(0))
                self.assertEqual([pide()[2][-4:], pide()[2][-4:]], [u(4), u(5)])      # ids seguidos: un compositor de verdad corta si no
                G, A, B = 0xFF000000, 0xFF000001, 0xFF000002
                di(4, 4, txt("DP-1")); di(5, 0, u(G)); di(G, 1, u(4))
                for i, (w, n) in enumerate(((A, "uno"), (B, "dos"))): di(5, 1, u(w)); di(w, 1, txt(n)); di(w, 3, u(1 - i)); di(G, 3, u(w))
                di(5, 2)
                self.assertEqual([(e["name"], e["activo"]) for e in json.loads(p.stdout.readline())["DP-1"]], [("uno", True), ("dos", False)])
                p.stdin.write(f"{B}\n"); p.stdin.flush()
                self.assertEqual([pide()[:2], pide()[:2]], [(B, 1), (5, 0)])          # activate, commit
                di(A, 3, u(0)); di(B, 3, u(1)); di(5, 2)
                self.assertEqual([e["activo"] for e in json.loads(p.stdout.readline())["DP-1"]], [False, True])
                di(A, 5); di(5, 2); self.assertEqual(len(json.loads(p.stdout.readline())["DP-1"]), 1)
                p.stdin.close(); self.assertEqual(p.wait(5), 0)                       # se va con el escritorio
            finally: p.kill(); p.wait(); p.stdout.close(); k.close()

    def test_pruebas_en_jaula(self):
        # 21/12/2026: un «kill $PPID» del guion acabó en «systemd --user» y cerró la sesión de verdad
        t = (RAIZ / "dev/probar-compositor.sh").read_text(encoding="utf-8")
        codigo = "\n".join(l for l in t.splitlines() if not l.lstrip().startswith("#"))
        self.assertNotIn("PPID", codigo); self.assertNotIn("pkill", codigo)
        self.assertIn("--unshare-pid", codigo); self.assertIn("--tmpfs /run/dbus", codigo)
        self.assertRegex(codigo, r'timeout "[^"]*" "\$\{JAULA\[@\]\}"')


if __name__ == "__main__":
    unittest.main()
