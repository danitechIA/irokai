"""Cifras que cambian cada 2 s (CPU, RAM…) sin animación: animarlas 450 ms eran ~65 fotogramas de pantalla completa en
cada cambio, con todo quieto («Hoy» abierto gastaba ~8 % de la gráfica; el widget Sistema, siempre). 04/12/2026."""
import re, unittest
from pathlib import Path

S = Path(__file__).resolve().parents[3] / "shell"


class CifrasSinAnimar(unittest.TestCase):
    def test(self):
        for f in ("modulos/hoy/Hoy.qml", "modulos/widgets/SistemaW.qml"):
            t = (S / f).read_text(encoding="utf-8")
            self.assertNotRegex(t, r"Behavior on (width|sweepAngle)", f)


if __name__ == "__main__":
    unittest.main()
