"""Auditoría 07/12/2026: «Mosaico automático» en Centro → Barra y dock cambiaba el ajuste pero no las ventanas: solo el
botón de los ajustes rápidos llamaba a «irokai _mosaico». Ahora lo aplica un único sitio al cambiar el ajuste."""
import re, unittest
from pathlib import Path

S = Path(__file__).resolve().parents[3] / "shell"


class MosaicoDesdeCentro(unittest.TestCase):
    def test_un_solo_sitio(self):
        s = (S / "servicios/Irokai.qml").read_text()
        self.assertRegex(s, r'onCambiado\(k\) \{ if \(k === "mosaico" && !Ajustes\.cargando\) raiz\.ejecutar\(\["_mosaico"')
        llamadas = [f for f in S.rglob("*.qml") if '"_mosaico"' in f.read_text()]
        self.assertEqual([f.name for f in llamadas], ["Irokai.qml"])

    def test_sin_bucle_de_import(self):
        self.assertIn('import "../nucleo"', (S / "servicios/Irokai.qml").read_text())


if __name__ == "__main__":
    unittest.main()
