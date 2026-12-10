"""Two settings stores, one owner each (see ARCHITECTURE.md, "Settings: one schema"):
the shell's settings live in shell/nucleo/Esquema.js (shell.json); system settings the CLI needs with the desktop off
live in irokai.conf and reach the Centre through aj("KEY") in Filas.js. A setting must never live in both, or the
two copies drift apart (one wins on some screens, the other on others)."""
import re, unittest, pathlib
R = pathlib.Path(__file__).resolve().parents[3] / "shell"


def plano(k):
    return k.replace("_", "").lower()


class AjustesDosSitios(unittest.TestCase):
    def test_ninguna_clave_en_los_dos(self):
        conf = set(re.findall(r'aj\("([A-Z_0-9]+)"\)', (R / "modulos/centro/Filas.js").read_text()))
        esquema = set(re.findall(r'\{ k: "([A-Za-z0-9]+)"', (R / "nucleo/Esquema.js").read_text()))
        self.assertGreater(len(conf), 10); self.assertGreater(len(esquema), 100)
        dobles = {k for k in conf if plano(k) in {plano(e) for e in esquema}}
        self.assertEqual(dobles, set(), "setting stored both in irokai.conf and in the schema")


if __name__ == "__main__":
    unittest.main()
