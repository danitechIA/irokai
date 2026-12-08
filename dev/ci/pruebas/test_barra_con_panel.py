"""Con un panel abierto, la barra sigue pulsable: el panel no recibe clics en la franja de la barra (máscara). Antes el
primer clic en la barra solo cerraba el panel y hacían falta dos para ir de «Hoy» a los ajustes rápidos (04/12/2026)."""
import unittest
from pathlib import Path

P = (Path(__file__).resolve().parents[3] / "shell/componentes/Panel.qml").read_text(encoding="utf-8")
B = (Path(__file__).resolve().parents[3] / "shell/modulos/barra/Barra.qml").read_text(encoding="utf-8")


class BarraConPanel(unittest.TestCase):
    def test(self):
        self.assertIn('(Paneles.superficies.barra || []).filter(b => b && b.screen === ventana.screen && b.visible)', P)
        self.assertIn("mask: Region { item: zonaClics }", P)
        self.assertIn("y: ventana.franjaArriba", P)
        self.assertIn("ventana.height - ventana.franjaArriba - ventana.franjaAbajo", P)
        self.assertIn('Paneles.registrar("barra", ventana)', B)


if __name__ == "__main__":
    unittest.main()
