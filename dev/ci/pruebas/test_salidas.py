"""share/salidas.py: qué pantallas se usan en sway y niri, sin dejar nunca todas apagadas."""
import importlib.util, io, contextlib, json, os, subprocess, tempfile, unittest
from unittest import mock

RAIZ = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))


class Falso:
    """Un compositor de mentira que apunta las órdenes; comprueba en cada una que quede algo encendido."""
    def __init__(self, *s): self.s = [dict(n=n, si=si, x=x, y=0, w=w if si else 0, h=h if si else 0, W=w, H=h, escala=1, modo=(w, h, 60000), modos=[(w, h, 59940), (w, h, 60000), (w, h, 143981), (1280, 720, 240000)]) for n, si, x, w, h in s]; self.o = []
    def salidas(self): return [dict(o) for o in self.s]
    def de(self, n): return next(o for o in self.s if o["n"] == n)
    def encender(self, n, si):
        o = self.de(n); o.update(si=si, w=o["W"] if si else 0, h=o["H"] if si else 0); self.o.append((n, si))
        assert any(x["si"] for x in self.s), "todas apagadas"
    def frecuencia(self, n, m): self.de(n)["modo"] = m; self.o.append((n, m))
    def escalar(self, n, e):
        o = self.de(n); e = float(e or 1); o.update(escala=e, w=int(o["W"] / e), h=int(o["H"] / e)); self.o.append((n, "escala", e))
    def colocar(self, n, x, y): self.de(n).update(x=x, y=y); self.o.append((n, x, y))


class Salidas(unittest.TestCase):
    def setUp(self):
        self.t = tempfile.TemporaryDirectory(); self.addCleanup(self.t.cleanup)
        e = mock.patch.dict(os.environ, {"HOME": self.t.name, "XDG_STATE_HOME": ""}); e.start(); self.addCleanup(e.stop)
        esp = importlib.util.spec_from_file_location("salidas", os.path.join(RAIZ, "share/salidas.py"))
        self.m = importlib.util.module_from_spec(esp); esp.loader.exec_module(self.m)

    def pide(self, f, *a):
        with mock.patch.object(self.m, "motor", lambda: f), contextlib.redirect_stdout(io.StringIO()) as s: self.m.main(list(a))
        return s.getvalue().strip()

    def dos(self): return Falso(("eDP-1", True, 0, 1920, 1080), ("HDMI-A-1", True, 1920, 2560, 1440))

    def test_externa_y_portatil(self):
        f = self.dos()
        self.pide(f, "externa"); self.assertEqual([o["si"] for o in f.s], [False, True])
        self.pide(f, "portatil"); self.assertEqual([o["si"] for o in f.s], [True, False])      # enciende una antes de apagar la otra

    def test_sin_externa_el_portatil_siempre_encendido(self):
        f = self.dos(); self.pide(f, "externa")
        f.s = [o for o in f.s if o["n"] == "eDP-1"]                                             # se desenchufa con el portátil apagado
        self.pide(f, "restaurar"); self.assertTrue(f.s[0]["si"])
        f = Falso(("DP-1", True, 0, 2560, 1440)); self.pide(f, "portatil"); self.assertTrue(f.s[0]["si"])   # un sobremesa

    def test_posiciones(self):
        for pos, dentro, fuera in (("izquierda", (2560, 0), (0, 0)), ("derecha", (0, 0), (1920, 0)), ("arriba", (0, 1440), (0, 0)), ("abajo", (0, 0), (0, 1080))):
            with self.subTest(pos=pos):
                f = self.dos(); self.pide(f, pos)
                self.assertEqual([(o["x"], o["y"]) for o in f.s], [dentro, fuera])

    def test_restaurar_no_repite_ni_decide_por_nadie(self):
        f = self.dos(); f.s[1]["x"] = 700
        self.pide(f, "restaurar"); self.assertEqual(f.o, [])                                    # nunca se ha elegido nada: manda el compositor
        self.pide(f, "derecha"); f.o = []
        self.pide(f, "restaurar"); self.assertEqual(f.o, [])                                    # ya está como toca: ninguna orden (no hay bucle)

    def pon(self, donde, que):
        p = os.path.join(self.t.name, donde); os.makedirs(os.path.dirname(p), exist_ok=True)
        with open(p, "w") as f: f.write(que + "\n")

    def test_frecuencia(self):
        f = self.dos(); self.pide(f, "restaurar"); self.assertEqual(f.o, [])                    # sin elegirla, no se toca
        for hz, sale in (("max", 143981), ("60", 60000), ("120", 143981), ("75", 60000)):       # la más cercana, sin cambiar de resolución
            with self.subTest(hz=hz):
                self.pon(".local/state/irokai/.hz", hz); self.pide(f, "restaurar")
                self.assertEqual([o["modo"] for o in f.s], [(1920, 1080, sale), (2560, 1440, sale)])
                f.o = []; self.pide(f, "restaurar"); self.assertEqual(f.o, [])
        self.pon(".local/state/irokai/.hz", "nada; raro"); self.pide(f, "restaurar"); self.assertEqual(f.o, [])

    def test_escala_antes_de_colocar(self):
        f = self.dos(); self.pon(".config/irokai/irokai.conf", "ESCALA_PORTATIL=1.5\nESCALA_EXTERNA=auto")
        self.pide(f, "derecha"); self.assertEqual((f.s[0]["escala"], f.s[1]["escala"], f.s[1]["x"]), (1.5, 1, 1280))
        self.pon(".config/irokai/irokai.conf", "ESCALA_PORTATIL=auto"); f.o = []
        self.pide(f, "restaurar"); self.assertEqual((f.s[0]["escala"], f.s[1]["x"]), (1, 1920))
        f.s[0]["escala"] = 1.25; f.o = []; self.pide(f, "restaurar"); self.assertEqual(f.o, []) # la que puso cada uno en su compositor se respeta

    def test_json_como_el_de_hyprland(self):
        d = json.loads(self.pide(self.dos(), "json"))
        self.assertEqual((d[0]["name"], d[0]["width"], d[0]["refreshRate"]), ("eDP-1", 1920, 60.0)); self.assertIn("1920x1080@143.98Hz", d[0]["availableModes"])

    def test_lo_que_no_se_puede(self):
        with self.assertRaises(SystemExit) as e: self.pide(self.dos(), "espejo")
        self.assertIn("Hyprland", str(e.exception))
        self.assertFalse(os.path.exists(os.path.join(self.t.name, ".config/hypr/.modo-pantallas")))

    def test_el_mismo_comando_que_en_hyprland(self):
        stubs = os.path.join(self.t.name, "bin"); os.makedirs(stubs)
        salidas = json.dumps({"eDP-1": {"logical": {"x": 0, "y": 0, "width": 1920, "height": 1080}}, "DP-2": {"logical": {"x": 1920, "y": 0, "width": 2560, "height": 1440}}})
        with open(os.path.join(stubs, "niri"), "w") as f: f.write(f"#!/bin/sh\necho \"$*\" >> \"$HOME/ordenes\"\n[ \"$3\" = outputs ] && echo '{salidas}'\n")
        os.chmod(os.path.join(stubs, "niri"), 0o755)
        e = {"HOME": self.t.name, "PATH": stubs + ":" + os.environ["PATH"], "NIRI_SOCKET": "/nada"}
        r = subprocess.run(["bash", os.path.join(RAIZ, "bin/pantallas"), "portatil"], capture_output=True, text=True, env=e)
        self.assertEqual((r.returncode, r.stdout.strip()), (0, "portatil"), r.stderr)
        self.assertIn("msg output DP-2 off", open(os.path.join(self.t.name, "ordenes")).read())


if __name__ == "__main__": unittest.main()
