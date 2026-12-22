"""Ajustes rápidos: la cabecera lleva tu foto (o el kanji), tu nombre y el tiempo encendido, calculado en un solo
sitio (Sistema.encendido) en vez de copiado en cada panel."""
import unittest
from pathlib import Path
import sys
sys.path.insert(0, str(Path(__file__).resolve().parent))
from fuente_qml import leer as leer_qml  # noqa: E402

R = Path(__file__).resolve().parents[3] / "shell"


class RapidosCabecera(unittest.TestCase):
    def test_cabecera(self):
        t = leer_qml(R / "modulos/rapidos/Rapidos.qml")
        # la foto la busca una sola vez Irokai.cara (~/.face), no cada panel
        self.assertIn("Irokai.cara", t)
        self.assertIn('"/.face"', leer_qml(R / "servicios/Irokai.qml"))
        self.assertIn('"Encendido " + panel.encendido', t)
        self.assertIn("Sistema.encendido()", t)

    def test_un_solo_calculo(self):
        self.assertIn("function encendido(): string", leer_qml(R / "servicios/Sistema.qml"))
        for f in ("modulos/hoy/HoyRevista.qml", "modulos/hoy/HoyPestanas.qml", "modulos/rapidos/Rapidos.qml"):
            self.assertNotIn('"/proc/uptime"', leer_qml(R / f), f)

    def test_bateria_y_disco(self):
        t = leer_qml(R / "modulos/rapidos/Rapidos.qml")
        self.assertIn("Signos.hayBateria", t)
        self.assertIn("Sistema.medirDisco()", t)
        self.assertIn("Sistema.discoTotal > 0", t)


if __name__ == "__main__":
    unittest.main()
