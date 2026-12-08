"""Auditoría 07/12/2026: el aviso de volumen «columna» cambiaba filas y columnas de su Grid a la vez; al moverlo de
abajo a un lado pasaba por 1×1 y el registro avisaba «Grid contains more visible items (2) than rows*columns (1)»."""
import unittest
from pathlib import Path

T = (Path(__file__).resolve().parents[3] / "shell/modulos/osd/Osd.qml").read_text()


class OsdRejilla(unittest.TestCase):
    def test_solo_columnas(self):
        self.assertNotIn("rows: ventana.lado", T)
        self.assertIn("columns: ventana.lado ? 1 : 2", T)
