"""La prueba de menús con el ratón de verdad (dev/probar-menus.py) necesita llegar a cada fila del Centro: pruebaCentro
mostrar(id) desplaza la lista hasta ella (como la rueda) y avisa si su sección está plegada."""
import unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3]


class CentroMostrar(unittest.TestCase):
    def test_ipc(self):
        t = (R / "shell/modulos/centro/CentroPanel.qml").read_text()
        self.assertIn("function mostrar(id: string): string", t)
        self.assertIn("lista.contentY = Math.max(0, Math.min(lista.contentHeight - lista.height", t)
        self.assertIn('"plegada"', t)
        self.assertIn("function pestanaActual(): string", t)

    def test_lo_usa_la_prueba(self):
        self.assertIn('"mostrar"', (R / "dev/probar-menus.py").read_text())
