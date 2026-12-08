"""Vista general y Super+Tab por ventanas: las miniaturas se capturan al abrir y luego 2 veces por segundo, no en cada
fotograma («live: true» copiaba cada fotograma de cada ventana: la vista gastaba 33 % de la Intel de media, 65 % de pico;
medido después: 2 % de media)."""
import unittest
from pathlib import Path

M = Path(__file__).resolve().parents[3] / "shell/modulos"


class VistaCapturas(unittest.TestCase):
    def test(self):
        for f in ("vista/Vista.qml", "cambiador/CambiadorApps.qml"):
            s = (M / f).read_text(encoding="utf-8")
            self.assertNotIn("live: true", s, f)
            self.assertIn("live: false", s, f)
            # la primera captura sale sola al estar listo el contexto; pedirla al poner la fuente avisaba «no recording
            # context is ready» (auditoría 07/12/2026); el refresco solo cuando ya hay imagen
            self.assertNotIn("onCaptureSourceChanged: if (captureSource) captureFrame()", s, f)
            self.assertIn(".hasContent) copia", s, f)
            self.assertIn("signal refrescar()", s, f)
            self.assertIn("Timer { interval: 500; repeat: true; running: panel.abierto", s, f)


if __name__ == "__main__":
    unittest.main()
