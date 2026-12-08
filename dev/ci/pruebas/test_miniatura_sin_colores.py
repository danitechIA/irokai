"""Regresión: la miniatura de un fondo sin colores calculados todavía llenaba el registro de «Unable to assign
[undefined] to QColor» (MiniEscritorio.qml, borde de la cápsula). Ahora todas las piezas usan c0, con color de reserva."""
import re, unittest
from pathlib import Path

T = (Path(__file__).resolve().parents[3] / "shell/componentes/MiniEscritorio.qml").read_text()


class MiniaturaSinColores(unittest.TestCase):
    def test_reserva(self):
        self.assertRegex(T, r'readonly property color c0: \(colores && colores.length && colores\[0\]\) \? colores\[0\] : "#')
        self.assertNotIn("m.colores[0]", T)
