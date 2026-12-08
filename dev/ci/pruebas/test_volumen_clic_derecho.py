"""Barra · volumen: clic derecho abre Ajustes rápidos directamente en Sonido; Rapidos acepta «sonido|wifi|bluetooth»."""
import unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3] / "shell/modulos"


class VolumenClicDerecho(unittest.TestCase):
    def test(self):
        b = (R / "barra/Barra.qml").read_text(encoding="utf-8")
        self.assertIn('else if (m.button === Qt.RightButton) Paneles.abrir("rapidos", "sonido")', b)
        q = (R / "rapidos/Rapidos.qml").read_text(encoding="utf-8")
        self.assertIn('["sonido", "wifi", "bluetooth"].indexOf(Paneles.argumento) >= 0 ? Paneles.argumento : "inicio"', q)


if __name__ == "__main__":
    unittest.main()
