"""Auditoría 07/12/2026: «Bloquear solo con el escritorio vacío» (BLOQUEO_VACIO) solo lo leía «irokai bloquear», el
camino de Noctalia; en Irokai 3 la inactividad la lleva Sesion.qml y el interruptor no hacía nada."""
import unittest
from pathlib import Path

T = (Path(__file__).resolve().parents[3] / "shell/servicios/Sesion.qml").read_text()


class BloqueoVacioV3(unittest.TestCase):
    def test_lee_el_ajuste(self):
        self.assertIn('/^BLOQUEO_VACIO="?si/m.test(text())', T)
        self.assertIn("watchChanges: true", T)

    def test_bloquear_y_apagar_lo_respetan(self):
        self.assertIn("if (isIdle && !raiz.respetaVacio()) raiz.bloquear()", T)
        self.assertIn("else if (!raiz.respetaVacio()) Hypr.pantallas(false)", T)

    def test_bloqueada_apaga_siempre(self):
        self.assertIn("soloVacio && !bloqueada && hayVentanasALaVista()", T)
