"""Ajustes rápidos · Wi-Fi: «Buscando redes…» solo mientras busca; sin redes al terminar, «No se ve ninguna red»;
sin tarjeta, «Este equipo no tiene Wi-Fi» (antes se quedaba buscando para siempre)."""
import unittest
from pathlib import Path
import sys
sys.path.insert(0, str(Path(__file__).resolve().parent))
from fuente_qml import leer as leer_qml  # noqa: E402

R = Path(__file__).resolve().parents[3] / "shell"


class Wifi(unittest.TestCase):
    def test_servicio(self):
        r = leer_qml(R / "servicios/Red.qml")
        self.assertIn("function escanear() { escaneado = false; escaneo.running = true }", r)
        self.assertIn("raiz.escaneado = true", r)
        self.assertIn('raiz.hayTarjeta = (partes[0] || "").split("\\n").some(l => l.split(":")[0] === "wifi")', r)

    def test_textos(self):
        q = leer_qml(R / "modulos/rapidos/VistaConexion.qml")
        self.assertIn('!Red.hayTarjeta ? "Este equipo no tiene Wi-Fi" : !Red.wifiEncendido ? "El Wi-Fi está apagado" : Red.escaneado ? "No se ve ninguna red Wi-Fi" : "Buscando redes…"', q)


if __name__ == "__main__":
    unittest.main()
