"""«Hoy» lateral: llena la altura con lo que cabe (horas, días, eventos o apps usadas) y las flechas de la semana cambian de semana."""
import unittest
from pathlib import Path
R = Path(__file__).resolve().parents[3] / "shell"
L = (R / "modulos/hoy/HoyLateral.qml").read_text(encoding="utf-8")

class HoyLateral(unittest.TestCase):
    def test_flechas(self):
        self.assertIn("onPulsado: tira.salto--", L); self.assertIn("onPulsado: tira.salto++", L)
        self.assertIn("+ 7 * salto", L); self.assertIn("function onAbriendo() { tira.salto = 0 }", L)
        self.assertIn("dia.toDateString() === Reloj.fecha.toDateString()", L)      # (con otra semana, «hoy» no puede ser el mismo día de otro año)
    def test_segun_altura(self):
        for t in ("visible: panel.conHoras", "visible: panel.diasVistos >= 3", "cuantos: panel.diasVistos", "Layout.fillHeight: true"): self.assertIn(t, L)
    def test_semana_compartida(self):
        self.assertIn("SemanaTiempo {", (R / "modulos/hoy/Hoy.qml").read_text(encoding="utf-8"))
        self.assertIn("SemanaTiempo 1.0 SemanaTiempo.qml", (R / "componentes/qmldir").read_text())

if __name__ == "__main__": unittest.main()
