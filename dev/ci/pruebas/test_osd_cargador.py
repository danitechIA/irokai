"""OSD: al enchufar o quitar el cargador de un portátil sale «Cargando · 54 %» / «Con batería · 54 %» (en un sobremesa, nada)."""
import unittest
from pathlib import Path
import sys
sys.path.insert(0, str(Path(__file__).resolve().parent))
from fuente_qml import leer as leer_qml  # noqa: E402

O = leer_qml(Path(__file__).resolve().parents[3] / "shell/modulos/osd/Osd.qml")


class OsdCargador(unittest.TestCase):
    def test(self):
        self.assertIn("import Quickshell.Services.UPower", O)
        self.assertIn("function onOnBatteryChanged()", O)
        self.assertIn("if (!d || !d.isLaptopBattery || !d.isPresent) return", O)
        self.assertIn('(UPower.onBattery ? "Con batería · " : "Cargando · ")', O)

    def test_no_repite_lo_que_ya_se_ve(self):
        r = Path(__file__).resolve().parents[3]
        o = (r / "shell/modulos/osd/Osd.qml").read_text(encoding="utf-8")
        self.assertIn("|| yaSeVe(i)) return", o)                    # con los ajustes rápidos abiertos, sus deslizadores ya lo dicen
        self.assertIn('property: "sinNiveles"', (r / "shell/modulos/rapidos/Rapidos.qml").read_text(encoding="utf-8"))
        # la marca de la lista Wi-Fi no pasa a las otras caras: al cambiar de cara se quedaba puesta y el indicador volvía a salir
        self.assertIn('!(sinNiveles && (Ajustes.a.rapidosCara || "panel") === "panel")', (r / "shell/nucleo/Paneles.qml").read_text(encoding="utf-8"))
        # y el monitor pinta la batería baja en rojo, como la barra
        self.assertIn("Signos.bateriaBaja ? Paleta.error", (r / "shell/modulos/sistema/Monitor.qml").read_text(encoding="utf-8"))
        self.assertNotIn('aviso "Cargando"', (r / "lib/irokai/71-energy.sh").read_text(encoding="utf-8"))   # salían el OSD y un aviso a la vez


if __name__ == "__main__":
    unittest.main()
