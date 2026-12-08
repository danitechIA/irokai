"""Regresión: dev/probar-clics.py daba por hecho dos pantallas lado a lado de 1920 px; con una encima de otra (el
portátil arriba y la externa abajo) la foto para ver si un clic cambió algo salía de la otra pantalla."""
import unittest
from pathlib import Path

T = (Path(__file__).resolve().parents[3] / "dev/probar-clics.py").read_text()


class ProbarClicsPantallas(unittest.TestCase):
    def test_pantalla_del_punto(self):
        self.assertIn("def pantalla_de(x, y):", T)
        self.assertNotIn("ox = 0 if x < 1920 else 1920", T)
        self.assertIn('foto(el["x"], el["y"])', T)
