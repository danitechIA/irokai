"""Clic en un aviso sin acción propia (kitty, notify-send…): trae la ventana de su app al frente. Antes no hacía
nada (04/12/2026, clics reales en el centro de avisos)."""
import unittest
from pathlib import Path

B = Path(__file__).resolve().parents[3] / "shell"


class AvisoEnfocaApp(unittest.TestCase):
    def test(self):
        a = (B / "modulos/notificaciones/Aviso.qml").read_text(encoding="utf-8")
        h = (B / "servicios/Hypr.qml").read_text(encoding="utf-8")
        n = (B / "servicios/Notificaciones.qml").read_text(encoding="utf-8")
        self.assertIn("Hypr.enfocarApp(app, viva ? n.desktopEntry : n.entrada)) Paneles.cerrar()", a)
        self.assertIn("onClicked: raiz.abrir()", a)      # el clic y el Intro del centro de avisos hacen lo mismo
        self.assertIn(".item.abrir()", (B / "modulos/notificaciones/Centro.qml").read_text(encoding="utf-8"))
        self.assertIn("function enfocarApp(nombre, entrada)", h)
        self.assertIn('entrada: n.desktopEntry || ""', n)


if __name__ == "__main__":
    unittest.main()
