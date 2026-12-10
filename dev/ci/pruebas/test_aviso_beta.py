"""Irokai 3 is in beta: the installer, `irokai --version`, the README, the Centre and the welcome say it may contain errors."""
import os, subprocess, unittest
REPO = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
leer = lambda *p: open(os.path.join(REPO, *p), encoding="utf-8").read()


class AvisoBeta(unittest.TestCase):
    def test_textos(self):
        for p in (("install.sh",), ("README.md",), ("shell", "modulos", "centro", "CentroPanel.qml"), ("shell", "modulos", "centro", "Bienvenida.qml")):
            with self.subTest(p=p):
                self.assertIn("puede contener errores", leer(*p))

    def test_version_lo_dice(self):
        r = subprocess.run(["bash", os.path.join(REPO, "bin", "irokai"), "--version"], capture_output=True, text=True,
                           env={**os.environ, "IROKAI_PRUEBAS": "1"})
        self.assertIn("beta", r.stdout)


if __name__ == "__main__":
    unittest.main()
