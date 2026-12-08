"""Sistema: la CPU necesita dos lecturas; la primera vez se repite a los 0,4 s (antes «Hoy» y el monitor enseñaban 0 %
durante 2 s al abrirse)."""
import unittest
from pathlib import Path

S = (Path(__file__).resolve().parents[3] / "shell/servicios/Sistema.qml").read_text(encoding="utf-8")


class PrimeraLectura(unittest.TestCase):
    def test(self):
        self.assertIn("Timer { id: segundaLectura; interval: 400; onTriggered: raiz.muestrear() }", S)
        self.assertIn("const primera = !raiz._prev", S)
        self.assertIn("if (primera) segundaLectura.start()", S)


if __name__ == "__main__":
    unittest.main()
