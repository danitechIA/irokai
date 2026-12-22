"""La barra de la canción se puede pulsar y arrastrar en todas partes, y da un solo salto al soltar (2026-12-22)."""
import re, unittest
from pathlib import Path
SHELL = Path(__file__).resolve().parents[3] / "shell"
ZONA = (SHELL / "componentes/ZonaCancion.qml").read_text(encoding="utf-8")


class ZonaCancion(unittest.TestCase):
    def test_un_solo_salto_al_soltar(self):
        self.assertEqual(ZONA.count("p.position ="), 1)
        self.assertIn("p.position =", re.search(r"onReleased:.*", ZONA).group(0))
        self.assertIn("largo - 1", ZONA)                  # soltarla al final del todo no se salta la canción
        self.assertIn("p.canSeek && largo > 0", ZONA)     # una radio no se puede mover

    def test_en_todas_las_barras(self):
        for f in ("modulos/hoy/HoyDash.qml", "modulos/hoy/HoyLateral.qml", "modulos/hoy/HoyPestanas.qml",
                  "modulos/rapidos/RapidosIsla.qml", "modulos/widgets/MusicaW.qml", "componentes/Reproductor.qml"):
            self.assertIn("ZonaCancion {", (SHELL / f).read_text(encoding="utf-8"), f)
        self.assertEqual((SHELL / "modulos/hoy/HoyDash.qml").read_text(encoding="utf-8").count("ZonaCancion {"), 2)


if __name__ == "__main__":
    unittest.main()
