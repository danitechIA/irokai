"""Modo archivos del lanzador: lo escrito se busca literal y por palabras; las carpetas tienen nombre (lanzador_archivos.js)."""
import shutil, subprocess, unittest
from pathlib import Path

AQUI = Path(__file__).resolve().parent


@unittest.skipIf(shutil.which("node") is None, "sin node")
class LanzadorArchivos(unittest.TestCase):
    def test_patron_y_entrada(self):
        r = subprocess.run(["node", str(AQUI / "lanzador_archivos.js")], capture_output=True, text=True, timeout=60)
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertIn("ok", r.stdout)


if __name__ == "__main__":
    unittest.main()
