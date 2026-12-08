"""Letras a pantalla completa: el fondo siempre es oscuro, así que la letra y los botones van claros con cualquier
tema. Con el tema claro salían en gris oscuro sobre oscuro y no se leían (04/12/2026)."""
import re, unittest
from pathlib import Path

L = (Path(__file__).resolve().parents[3] / "shell/modulos/letras/LetrasPanel.qml").read_text(encoding="utf-8")


class LetrasLegibles(unittest.TestCase):
    def test(self):
        self.assertIn('readonly property color tinta: "#f4f4f4"', L)
        self.assertNotRegex(L, r"Paleta\.(texto|suave)\b")         # nada del tema (oscuro en el claro)
        self.assertEqual(L.count("sobreOscuro: true"), 3)


if __name__ == "__main__":
    unittest.main()
