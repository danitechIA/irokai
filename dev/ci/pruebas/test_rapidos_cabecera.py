"""Ajustes rápidos: la cabecera lleva tu foto (o el kanji), tu nombre y el tiempo encendido, calculado en un solo
sitio (Sistema.encendido) en vez de copiado en cada panel."""
import unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3] / "shell"


class RapidosCabecera(unittest.TestCase):
    def test_cabecera(self):
        t = (R / "modulos/rapidos/Rapidos.qml").read_text()
        # la foto la busca una sola vez Irokai.cara (~/.face), no cada panel
        self.assertIn("Irokai.cara", t)
        self.assertIn('"/.face"', (R / "servicios/Irokai.qml").read_text())
        self.assertIn('" · encendido " + panel.encendido', t)
        self.assertIn("Sistema.encendido()", t)

    def test_un_solo_calculo(self):
        self.assertIn("function encendido(): string", (R / "servicios/Sistema.qml").read_text())
        for f in ("modulos/hoy/HoyRevista.qml", "modulos/hoy/HoyPestanas.qml", "modulos/rapidos/Rapidos.qml"):
            self.assertNotIn('"/proc/uptime"', (R / f).read_text(), f)

    def test_bateria_y_disco(self):
        t = (R / "modulos/rapidos/Rapidos.qml").read_text()
        self.assertIn("b.isLaptopBattery", t)
        self.assertIn("Sistema.medirDisco()", t)
        self.assertIn("Sistema.discoTotal > 0", t)


if __name__ == "__main__":
    unittest.main()
