"""Auditoría 07/12/2026: «Cristal esmerilado» decía «Paneles translúcidos con desenfoque», pero los paneles son siempre
de cristal (Rendimiento.vidrio) y el ajuste solo hace más translúcidos la barra, el dock y el marco. El texto dice ahora
eso; y los paneles siguen sin leer el ajuste (si alguien lo conecta a ellos, que cambie también el texto)."""
import unittest
from pathlib import Path

S = Path(__file__).resolve().parents[3] / "shell"


class CristalDiceLoQueHace(unittest.TestCase):
    def test(self):
        e = (S / "nucleo/Esquema.js").read_text()
        self.assertIn('t: "Barra y dock de cristal"', e)
        for f in ("componentes/Panel.qml", "componentes/Tarjeta.qml"):
            self.assertNotRegex((S / f).read_text(), r"\ba\.cristal\b", f)
        self.assertIn("Ajustes.a.cristal", (S / "modulos/dock/Dock.qml").read_text())
