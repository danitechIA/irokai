"""Calculadora del lanzador: punto o coma decimal, %, unidades y cómo se enseña el resultado (lanzador_calculo.js)."""
import shutil, subprocess, unittest
from pathlib import Path

AQUI = Path(__file__).resolve().parent


@unittest.skipIf(shutil.which("node") is None, "sin node")
class LanzadorCalculo(unittest.TestCase):
    def test_preparar_y_resultado(self):
        r = subprocess.run(["node", str(AQUI / "lanzador_calculo.js")], capture_output=True, text=True, timeout=60)
        self.assertEqual(r.returncode, 0, r.stderr)
