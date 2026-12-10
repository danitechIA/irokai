"""Bar and dock each have their own "which screens" setting, and both use the same filter in shell.qml.
(The bar row was called just «En qué pantallas» and people expected it to switch displays on/off or move the dock.)"""
import unittest
from pathlib import Path

REPO = Path(__file__).resolve().parents[3]


class PantallasBarraDock(unittest.TestCase):
    def test_settings_and_filter(self):
        esquema = (REPO / "shell/nucleo/Esquema.js").read_text(encoding="utf-8")
        shell = (REPO / "shell/shell.qml").read_text(encoding="utf-8")
        self.assertIn('k: "dockPantallas"', esquema)
        self.assertIn('t: "Barra en qué pantallas"', esquema)
        self.assertIn("filtrarPantallas(Ajustes.a.dockPantallas); Dock {}", shell)
        self.assertIn("pantallasBarra: filtrarPantallas(Ajustes.a.barraPantallas)", shell)


if __name__ == "__main__":
    unittest.main()
