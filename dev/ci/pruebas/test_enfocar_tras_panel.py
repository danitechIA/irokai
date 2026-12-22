"""Hypr.enfocar repite el foco a los 150 ms: pedido al cerrarse un panel (Super+Tab, vista general), el panel aún tenía el
teclado y al irse Hyprland devolvía el foco a la ventana de antes (03/12/2026: Super+Tab no cambiaba de app)."""
import unittest
from pathlib import Path

H = (Path(__file__).resolve().parents[3] / "shell/servicios/Hypr.qml").read_text(encoding="utf-8")


class EnfocarTrasPanel(unittest.TestCase):
    def test(self):
        self.assertIn("Escena.m.dispatch(o); otraVez.orden = o; otraVez.restart()", H)
        # también ir a un escritorio desde la vista general (04/12/2026: volvía al escritorio de antes)
        self.assertRegex(H, r'function irEscritorio\(e, m\) \{(?:(?!\n    function)[\s\S])*otraVezSi\(')
        self.assertRegex(H, r'function enfocar\(d\) \{[^\n]*otraVezSi\(')
        self.assertIn("Timer { id: otraVez; property string orden: \"\"; interval: 150; onTriggered: if (orden) Escena.m.dispatch(orden) }", H)


if __name__ == "__main__":
    unittest.main()
