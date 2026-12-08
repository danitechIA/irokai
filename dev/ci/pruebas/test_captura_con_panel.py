"""Super+Shift+S con un panel de Irokai abierto (Centro, ajustes rápidos, lanzador…): el panel sale en la captura.
Antes el editor cerraba el panel antes de congelar la pantalla y no había forma de capturar los menús."""
import re, unittest
from pathlib import Path

C = (Path(__file__).resolve().parents[3] / "shell/servicios/Captura.qml").read_text(encoding="utf-8")


class CapturaConPanel(unittest.TestCase):
    def test(self):
        editar = C[C.index("function editar()"):C.index("Process {", C.index("function editar()"))]
        self.assertNotIn("Paneles.cerrar()", editar)
        self.assertIn('Paneles.abierto === "captura") return', editar)
        self.assertIn('"sleep 0.05; grim "', editar)


if __name__ == "__main__":
    unittest.main()
