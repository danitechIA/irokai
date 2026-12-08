"""OSD: al enchufar o quitar el cargador de un portátil sale «Cargando · 54 %» / «Con batería · 54 %» (en un sobremesa, nada)."""
import unittest
from pathlib import Path

O = (Path(__file__).resolve().parents[3] / "shell/modulos/osd/Osd.qml").read_text(encoding="utf-8")


class OsdCargador(unittest.TestCase):
    def test(self):
        self.assertIn("import Quickshell.Services.UPower", O)
        self.assertIn("function onOnBatteryChanged()", O)
        self.assertIn("if (!d || !d.isLaptopBattery || !d.isPresent) return", O)
        self.assertIn('(UPower.onBattery ? "Con batería · " : "Cargando · ")', O)


if __name__ == "__main__":
    unittest.main()
