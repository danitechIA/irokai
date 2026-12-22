"""El Centro pregunta al compositor una sola vez (compositor_datos), el cargador se reconoce por su tipo (AC0, USB-C…) y salir del
modo juego o ahorro no apaga un «No molestar» que ya estaba puesto (22/12/2026)."""
import json, os, subprocess, sys, tempfile, unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(R / "share"))
from compositor_datos import datos


class Compositor(unittest.TestCase):
    def test_respuesta_de_hyprctl_batch(self):
        m = {"width": 1920, "height": 1080, "availableModes": ["1920x1080@60.00Hz", "1920x1080@143.98Hz", "1280x720@75.00Hz"]}
        t = "\n\n".join(json.dumps(x) for x in ([m, m], {"mice": [{"name": "elan-touchpad"}]}, {"option": "input:kb_layout", "str": "es,us"},
            {"option": "input:sensitivity", "float": -0.25}, {"option": "input:accel_profile", "str": "flat"},
            {"option": "input:touchpad:natural_scroll", "bool": True}, {"option": "input:touchpad:tap_to_click", "int": 0}))
        self.assertEqual(datos(t), ["60,144", "true", "es,us", "-0.250000", "no", "si", "no", "si"])

    def test_sin_hyprland(self):
        self.assertEqual(datos(""), ["", "false", "", "", "si", "no", "no", "no"])
        self.assertEqual(datos('unknown request\n[{"name":"DP-1"},{"name":"DP-2"}]')[1], "true")


class ConCasa(unittest.TestCase):
    def setUp(self):
        self.t = tempfile.TemporaryDirectory(); self.addCleanup(self.t.cleanup); self.h = Path(self.t.name)
        stub = self.h / "stub"; stub.mkdir()
        for c in ("hyprctl", "notify-send", "systemctl", "pkill", "pgrep", "powerprofilesctl", "dbus-update-activation-environment"):
            (stub / c).write_text("#!/bin/sh\nexit 1\n"); (stub / c).chmod(0o755)
        self.reg = self.h / "qs.log"
        (stub / "qs").write_text(f'#!/bin/sh\necho "$*" >> {self.reg}\ncase "$*" in *"obtener noMolestar"*) cat {self.h}/dnd ;; esac\n'); (stub / "qs").chmod(0o755)
        self.env = {"HOME": str(self.h), "IROKAI_PRUEBAS": "1", "PATH": f"{stub}:/usr/bin:/bin", "LANG": "C.UTF-8", "TERM": "dumb", "IROKAI_BATERIA": str(self.h / "ps")}

    def irokai(self, *a):
        return subprocess.run(["bash", str(R / "bin/irokai"), *a], env=self.env, capture_output=True, text=True, timeout=60, stdin=subprocess.DEVNULL)

    def fuente(self, **d):
        for n, (tipo, on) in d.items():
            p = self.h / "ps" / n; p.mkdir(parents=True, exist_ok=True); (p / "type").write_text(tipo + "\n")
            if on is not None: (p / "online").write_text(f"{on}\n")

    def enchufado(self):
        orden = f'IROKAI_BATERIA={self.h}/ps; ' + subprocess.run(["sed", "-n", "/^enchufado()/,/^}/p", str(R / "lib/irokai/71-energy.sh")], capture_output=True, text=True).stdout + "enchufado"
        return subprocess.run(["bash", "-c", orden]).returncode == 0

    def test_cargador_por_tipo(self):
        self.assertTrue(self.enchufado())                                   # sobremesa: nada de nada
        self.fuente(**{"ucsi-source-psy-1": ("USB", 0)}); self.assertTrue(self.enchufado())      # sobremesa con USB-C
        self.fuente(BAT0=("Battery", None)); self.assertFalse(self.enchufado())
        self.fuente(AC0=("Mains", 0)); self.assertFalse(self.enchufado())
        self.fuente(**{"ucsi-source-psy-1": ("USB", 1)}); self.assertTrue(self.enchufado())      # cargando por USB-C con AC0 a cero
        self.fuente(**{"ucsi-source-psy-1": ("USB", 0), "AC0": ("Mains", 1)}); self.assertTrue(self.enchufado())

    def modos(self, dnd):
        (self.h / "dnd").write_text(dnd + "\n"); self.reg.write_text("")
        self.irokai("modo", "juego"); self.irokai("modo", "ahorro"); self.irokai("modo", "normal")
        return "noMolestar no" in self.reg.read_text()

    def test_no_molestar_se_queda_como_estaba(self):
        self.assertTrue(self.modos("false"))
        self.assertFalse(self.modos("true"))
        self.assertTrue(self.modos("false"))            # y no se acuerda de la vez anterior


if __name__ == "__main__":
    unittest.main()
