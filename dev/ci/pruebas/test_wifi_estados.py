"""Ajustes rápidos · Wi-Fi: «Buscando redes…» solo mientras busca; sin redes al terminar, «No se ve ninguna red»;
sin tarjeta, «Este equipo no tiene Wi-Fi» (antes se quedaba buscando para siempre)."""
import unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3] / "shell"


class Wifi(unittest.TestCase):
    def test_servicio(self):
        r = (R / "servicios/Red.qml").read_text(encoding="utf-8")
        self.assertIn("function escanear() { escaneado = false; escaneo.running = true }", r)
        self.assertIn("raiz.escaneado = true", r)
        self.assertIn('raiz.hayTarjeta = (partes[0] || "").split("\\n").some(l => l.split(":")[0] === "wifi")', r)

    def test_textos(self):
        q = (R / "modulos/rapidos/Rapidos.qml").read_text(encoding="utf-8")
        self.assertIn('!Red.hayTarjeta ? "Este equipo no tiene Wi-Fi" : !Red.wifiEncendido ? "El Wi-Fi está apagado" : Red.escaneado ? "No se ve ninguna red Wi-Fi" : "Buscando redes…"', q)


if __name__ == "__main__":
    unittest.main()
