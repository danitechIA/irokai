"""Búsqueda de apps del lanzador (servicios/Puntuar.js): sin ruido de letras sueltas, con descripción y categorías en español."""
import shutil, subprocess, unittest
from pathlib import Path

AQUI = Path(__file__).resolve().parent


@unittest.skipIf(shutil.which("node") is None, "sin node")
class AppsBuscar(unittest.TestCase):
    def test_buscar(self):
        r = subprocess.run(["node", str(AQUI / "apps_buscar.js")], capture_output=True, text=True, timeout=60)
        self.assertEqual(r.returncode, 0, r.stderr)


if __name__ == "__main__":
    unittest.main()
