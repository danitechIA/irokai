"""La barra está siempre a la vista: una animación sin fin la redibuja entera en cada fotograma, desenfoque incluido.
22/12/2026: la carátula girando gastaba ~9 % de un núcleo mientras sonaba algo (hasta un vídeo sin sonido de una web)."""
import unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3] / "shell"


class BarraQuieta(unittest.TestCase):
    def test_sin_animaciones_infinitas(self):
        for f in (R / "modulos/barra").glob("*.qml"):
            self.assertNotIn("Animation.Infinite", f.read_text(encoding="utf-8"), f.name)

    def test_la_caratula_gira_a_pasos(self):
        self.assertIn("interval: 100", (R / "componentes/GiroLento.qml").read_text(encoding="utf-8"))
        for b in ("Barra", "BarraBurbujas"):
            self.assertIn("GiroLento {", (R / f"modulos/barra/{b}.qml").read_text(encoding="utf-8"))


if __name__ == "__main__":
    unittest.main()
