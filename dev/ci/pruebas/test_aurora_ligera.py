"""Fondo vivo «Aurora» ligero (05/12/2026): a 30 fps y resolución completa se llevaba ~25 % de la Intel con el escritorio
vacío. Ahora: ~8 fps (paso de ~1 px), media resolución y quieta con un panel abierto (lo tapa)."""
import re, unittest
from pathlib import Path

E = (Path(__file__).resolve().parents[3] / "shell/modulos/fondo/Escritorio.qml").read_text(encoding="utf-8")
A = E[E.index("id: aurora"):E.index("Clic derecho en el escritorio")]


class AuroraLigera(unittest.TestCase):
    def test_media_resolucion(self):
        self.assertIn("layer.textureSize: Qt.size(Math.ceil(width / 2), Math.ceil(height / 2))", A)

    def test_pocos_fps_y_misma_velocidad(self):
        self.assertIn("interval: Math.round(Math.max(50, 125 / Math.max(0.3, Ajustes.a.fondoVivoVelocidad)))", A)
        self.assertIn("aurora.tiempo += pasoAurora.interval / 1000 * Ajustes.a.fondoVivoVelocidad", A)   # igual de rápida

    def test_quieta_con_panel(self):
        self.assertIn('Paneles.abierto === ""', A)


if __name__ == "__main__":
    unittest.main()
