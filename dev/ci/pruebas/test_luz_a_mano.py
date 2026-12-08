"""Luz nocturna: pulsarla (ajustes rápidos, barra, Super+Alt+N) fuera de su horario la enciende YA, hasta el fin del
tramo nocturno. Antes solo cambiaba el ajuste: el botón se marcaba y la pantalla seguía igual hasta las 21 h
(04/12/2026, probado con ratón real a las 18:28)."""
import re, unittest
from pathlib import Path

B = Path(__file__).resolve().parents[3] / "shell"
P = (B / "servicios/Pantalla.qml").read_text(encoding="utf-8")
R = (B / "modulos/rapidos/Rapidos.qml").read_text(encoding="utf-8")
BA = (B / "modulos/barra/Barra.qml").read_text(encoding="utf-8")


class LuzAMano(unittest.TestCase):
    def test_forzada_dentro_de_noche_ahora(self):
        self.assertIn("Reloj.fecha.getTime() < raiz.luzForzadaHasta) return true", P)
        self.assertIn("function alternarLuz(v)", P)
        self.assertIn("luzForzadaHasta = finDelTramo()", P)

    def test_todos_los_botones_usan_alternar(self):
        self.assertIn('case "luz": Pantalla.alternarLuz()', R)
        self.assertIn("onPulsado: Pantalla.alternarLuz()", BA)
        self.assertIn("raiz.alternarLuz(", P)
        # el botón se ve encendido solo si la pantalla lo está de verdad
        self.assertIn('modelData === "luz" ? Pantalla.nocheAhora', R)
        for t in (R, BA):
            self.assertNotRegex(t, r"luzNocturna\s*=\s*!")


if __name__ == "__main__":
    unittest.main()
