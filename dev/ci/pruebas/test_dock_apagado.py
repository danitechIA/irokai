"""Auditoría 07/12/2026: con el dock apagado, el Centro seguía enseñando sus 10 ajustes (posición, tamaño, lupa…) y no
hacían nada. Ahora solo salen con el dock encendido (como las piezas con la barra de piezas)."""
import re, unittest
from pathlib import Path

T = (Path(__file__).resolve().parents[3] / "shell/nucleo/Esquema.js").read_text()


class DockApagado(unittest.TestCase):
    def test_marco(self):
        # (igual: el grosor y el redondeo del marco no hacen nada con el marco apagado)
        for k in ("marcoGrosor", "marcoRadio"):
            self.assertIn(f'{{ k: "{k}", mostrarSi: (a) => a.marcoPantalla,', T)

    def test(self):
        filas = re.findall(r'\{ k: "(dock\w+)",([^\n]*)s: "DOCK"', T)
        self.assertGreaterEqual(len(filas), 10)
        for k, resto in filas:
            if k != "dockVisible": self.assertIn("mostrarSi: (a) => a.dockVisible", resto, k)
