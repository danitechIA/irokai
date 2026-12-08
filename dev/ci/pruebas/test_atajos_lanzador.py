"""Chuleta de atajos (Super+H): además de las teclas, «En el lanzador» con los prefijos (= > : / ? . # !) y los
temporizadores; aparece aunque falle la lectura de los atajos de Hyprland."""
import unittest
from pathlib import Path

A = (Path(__file__).resolve().parents[3] / "shell/modulos/atajos/Atajos.qml").read_text(encoding="utf-8")


class AtajosLanzador(unittest.TestCase):
    def test(self):
        self.assertIn('c: "En el lanzador"', A)
        self.assertIn("panel.todos = t.concat(panel.lanzador)", A)
        for p in ('["=", ', '[">", ', '[":", ', '["/", ', '["?", ', '[".", ', '["#", ', '["!", ', '["t 10 min", '):
            self.assertIn(p, A)


if __name__ == "__main__":
    unittest.main()
