"""Regresión 06/12/2026: al pedir bandas con cava en marcha se asignaba «cava.running», que rompía el enlace con
«activo»: cava seguía funcionando (y el shell recibiendo barras a 30 fps) aunque la música se parase."""
import re
import unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3] / "shell"


class VisualizadorSePara(unittest.TestCase):
    def test_running_sigue_enlazado(self):
        t = (R / "servicios/Visualizador.qml").read_text()
        self.assertIn("running: raiz.activo && !raiz.reiniciando", t)
        self.assertIsNone(re.search(r"cava\.running\s*=[^=]", t), "asignar cava.running rompe el enlace con «activo»")


if __name__ == "__main__":
    unittest.main()
