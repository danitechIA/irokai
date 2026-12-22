"""El Centro marca el escritorio guardado que está puesto: guardar, renombrar y duplicar lo llevan bien, y el punto del
historial guarda el escritorio como estaba ANTES del cambio (IROKAI_AJUSTES_ANTES), no como quedó."""
import json, os, pathlib, subprocess, tempfile, unittest

R = pathlib.Path(__file__).resolve().parents[3]


class PerfilPuesto(unittest.TestCase):
    def setUp(self):
        self.t = tempfile.TemporaryDirectory(); self.casa = pathlib.Path(self.t.name)
        stub = self.casa / "stub"; stub.mkdir()
        for o in ("qs", "hyprctl", "grim", "notify-send", "systemctl", "systemd-run"):
            (stub / o).write_text("#!/bin/sh\nexit 1\n"); (stub / o).chmod(0o755)
        (self.casa / ".config/irokai").mkdir(parents=True)
        (self.casa / ".config/irokai/shell.json").write_text('{"radio": 5}')
        self.env = {"HOME": str(self.casa), "PATH": f"{stub}:/usr/bin:/bin", "IROKAI_PRUEBAS": "1", "LANG": "C.UTF-8", "IROKAI_HOME": str(R)}

    def tearDown(self): self.t.cleanup()

    def irokai(self, *a, **e):
        return subprocess.run([str(R / "bin/irokai"), *a], env={**self.env, **e}, capture_output=True, text=True, timeout=60)

    def puesto(self):
        f = self.casa / ".local/state/irokai/perfil"
        return f.read_text().strip() if f.exists() else ""

    def test_marca(self):
        r = self.irokai("perfil", "guardar", "Tarde"); self.assertEqual(r.returncode, 0, r.stderr)
        self.assertEqual(self.puesto(), "Tarde")
        self.irokai("perfil", "renombrar", "Tarde", "Noche"); self.assertEqual(self.puesto(), "Noche")
        self.irokai("perfil", "duplicar", "Noche", "Otra"); self.assertEqual(self.puesto(), "Noche")

    def test_historial_antes_del_cambio(self):
        r = self.irokai("historial", "guardar", "Antes de «X»", IROKAI_AJUSTES_ANTES='{"radio": 21}'); self.assertEqual(r.returncode, 0, r.stderr)
        d = list((self.casa / ".config/irokai/perfiles").glob("_h-*")); self.assertEqual(len(d), 1)
        self.assertEqual(json.loads((d[0] / "escritorio.json").read_text()), {"radio": 21})
        self.assertEqual((d[0] / "motivo").read_text().strip(), "Antes de «X»")
        self.assertEqual(self.puesto(), "", "un punto del historial no es un escritorio tuyo")


if __name__ == "__main__":
    unittest.main()
