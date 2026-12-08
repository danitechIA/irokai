"""Barra: las cifras que cambian cada segundo (CPU, RAM, temperatura, red) tienen ancho fijo: si no, toda la barra bailaba."""
import re, unittest
from pathlib import Path

QML = (Path(__file__).resolve().parents[3] / "shell/modulos/barra/Barra.qml").read_text(encoding="utf-8")


class BarraCifras(unittest.TestCase):
    def test_ancho_fijo(self):
        cifra = re.search(r"component Cifra: Isla \{[\s\S]*?\n    \}", QML).group(0)
        self.assertIn('text: "100%"', cifra)
        self.assertIn("width: Math.max(implicitWidth, anchoCifra.advanceWidth)", cifra)
        self.assertIn('text: "󰇚 999 KB/s"', QML)
        self.assertEqual(QML.count("width: Math.max(implicitWidth, anchoRed.advanceWidth)"), 2)


    def test_osd_por_encima_del_100(self):
        osd = (Path(__file__).resolve().parents[3] / "shell/modulos/osd/Osd.qml").read_text(encoding="utf-8")
        self.assertIn("color: ventana.valor > 1.001 ? Paleta.error : Paleta.neon", osd)


if __name__ == "__main__":
    unittest.main()
