"""No molestar durante un rato (1 h, 3 h, hasta mañana a las 8): se quita solo al llegar la hora y, si lo
apagas a mano, se olvida la hora. Las opciones salen en lugar de los dos botones de debajo (una fila nueva movía el panel)."""
import unittest
from pathlib import Path

S = Path(__file__).resolve().parents[3] / "shell"


class NoMolestarDurante(unittest.TestCase):
    def test(self):
        self.assertIn('{ k: "noMolestarFin", tipo: "dato", def: 0, comp: false }', (S / "nucleo/Esquema.js").read_text(encoding="utf-8"))
        n = (S / "servicios/Notificaciones.qml").read_text(encoding="utf-8")
        self.assertIn("function noMolestarDurante(ms)", n)
        self.assertIn("running: Ajustes.a.noMolestar && Ajustes.a.noMolestarFin > 0", n)
        self.assertIn("if (Date.now() >= Ajustes.a.noMolestarFin) { Ajustes.a.noMolestar = false; Ajustes.a.noMolestarFin = 0", n)
        self.assertIn("d.setHours(8, 0, 0, 0)", n)
        r = (S / "modulos/rapidos/Rapidos.qml").read_text(encoding="utf-8")
        self.assertIn("anchors.fill: parent; spacing: 3; visible: panel.dndOpciones", r)
        self.assertIn("onMas: panel.dndOpciones = !panel.dndOpciones", r)


if __name__ == "__main__":
    unittest.main()
