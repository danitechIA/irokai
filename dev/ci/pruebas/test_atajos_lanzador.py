"""Chuleta de atajos (Super+H): además de las teclas, «En el lanzador» con los prefijos (= > : / ? . # !) y los
temporizadores; aparece aunque falle la lectura de los atajos de Hyprland."""
import unittest
from pathlib import Path
import sys
sys.path.insert(0, str(Path(__file__).resolve().parent))
from fuente_qml import leer as leer_qml  # noqa: E402

A = leer_qml(Path(__file__).resolve().parents[3] / "shell/modulos/atajos/Atajos.qml")


class AtajosLanzador(unittest.TestCase):
    def test(self):
        self.assertIn('c: "En el lanzador"', A)
        self.assertIn(".concat(panel.lanzador)", A)
        for p in ('["=", ', '[">", ', '[":", ', '["/", ', '["?", ', '[".", ', '["#", ', '["!", ', '["t 10 min", '):
            self.assertIn(p, A)


if __name__ == "__main__":
    unittest.main()
