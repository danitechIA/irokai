"""Todas las filas del Centro se generan y cada control se puede «pulsar» sin errores de JavaScript (centro_filas.js)."""
import json, shutil, subprocess, unittest
from pathlib import Path

AQUI = Path(__file__).resolve().parent


@unittest.skipIf(shutil.which("node") is None, "sin node")
class CentroFilas(unittest.TestCase):
    def test_todas_las_pestanas_sin_errores(self):
        r = subprocess.run(["node", str(AQUI / "centro_filas.js")], capture_output=True, text=True, timeout=60)
        self.assertEqual(r.returncode, 0, r.stderr)
        d = json.loads(r.stdout)
        self.assertEqual(d["malas"], [])
        self.assertGreater(d["filas"], 300)
        for p in ("inicio", "diseno", "barra", "movimiento", "avisos", "pantalla", "widgets", "apariencia", "ajustes",
                  "editor", "arranque", "perfiles", "atajos", "usuario"):
            self.assertIn(p, d["pestanas"])


if __name__ == "__main__":
    unittest.main()
