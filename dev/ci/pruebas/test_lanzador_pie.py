"""Lanzador: la línea de ayuda de abajo se parte en dos si no cabe (se salía por los lados) y menciona los temporizadores."""
import unittest
from pathlib import Path

L = (Path(__file__).resolve().parents[3] / "shell/modulos/lanzador/Lanzador.qml").read_text(encoding="utf-8")


class Pie(unittest.TestCase):
    def test(self):
        self.assertIn("horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap", L)
        self.assertIn("«t 10 min» temporizador", L)
        self.assertIn("3 horas a minutos", L)


if __name__ == "__main__":
    unittest.main()
