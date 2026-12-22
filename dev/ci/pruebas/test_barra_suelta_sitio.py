"""22/12/2026: al pasar a «Lienzo» (barra que se esconde) desde un escritorio con otra forma de barra quedaba para siempre una
franja vacía arriba: la barra nueva soltaba su sitio antes de estar en pantalla y esa orden se perdía."""
import unittest
from pathlib import Path
B = Path(__file__).resolve().parents[3] / "shell/modulos/barra"

class Sitio(unittest.TestCase):
    def test_todas_esperan(self):
        n = 0
        for f in B.glob("Barra*.qml"):
            for l in f.read_text(encoding="utf-8").split("\n"):
                if l.strip().startswith("exclusiveZone:"):
                    n += 1; self.assertTrue("ocultar.sinSitio ? 0" in l or "(listo && aj.barraAutoOcultar) ? 0" in l, f.name)
        self.assertGreaterEqual(n, 14)
        self.assertIn("sinSitio: listo && Ajustes.a.barraAutoOcultar", (B / "Ocultar.qml").read_text(encoding="utf-8"))

if __name__ == "__main__": unittest.main()
