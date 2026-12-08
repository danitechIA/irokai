"""Ajustes rápidos: «Modo juego» y «Ahorro» alternan con el modo de verdad («modo alternar-…», que lee el archivo al
ejecutarse), no con la copia del panel: con la copia desfasada, pulsar Ahorro para salir no hacía nada (04/12/2026,
probado con ratón real)."""
import unittest
from pathlib import Path

R = (Path(__file__).resolve().parents[3] / "shell/modulos/rapidos/Rapidos.qml").read_text(encoding="utf-8")


class ModoAlternar(unittest.TestCase):
    def test(self):
        self.assertIn('case "juego": Irokai.ejecutar(["modo", "alternar-juego"])', R)
        self.assertIn('case "ahorro": Irokai.ejecutar(["modo", "alternar-ahorro"])', R)


if __name__ == "__main__":
    unittest.main()
