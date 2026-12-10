"""Perfil «Cápsula»: una sola cápsula centrada con borde degradado y el menú de apagar en círculos."""
import unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3] / "shell"


class EstiloCapsula(unittest.TestCase):
    def test_barra_capsula(self):
        t = (R / "modulos/barra/BarraCapsula.qml").read_text()
        self.assertIn("readonly property bool abajo", t)
        self.assertRegex(t, r"(?m)^BarraBase \{")   # window, registration, audio: BarraBase.qml
        self.assertIn("Math.max(680", t)                   # cápsula de 680 px como mínimo
        self.assertIn("gradient: Gradient", t)             # el borde en degradado
        self.assertIn("mask: Region { item: ocultar.escondida ? ocultar.franja : capsula }", t)  # fuera de la cápsula, los clics pasan al escritorio
        self.assertNotIn("parent.parent", t)
        s = (R / "shell.qml").read_text()
        self.assertIn('Ajustes.a.barraCara === "capsula"', s)
        self.assertIn("BarraCapsula {}", s)
        self.assertRegex(s, r"barraPropia:[^\n]*barraCapsula")
        self.assertIn('["capsula", "Cápsula', (R / "nucleo/Esquema.js").read_text())

    def test_sesion_circulos(self):
        t = (R / "modulos/sesion/Sesion_.qml").read_text()
        self.assertIn('readonly property bool circulos: Ajustes.a.sesionCara === "circulos"', t)
        self.assertRegex(t, r"cristalSolo: !cuadrante && !(circulos|enCirculos)")
        self.assertIn('["circulos", "Círculos', (R / "nucleo/Esquema.js").read_text())

    def test_look(self):
        l = (R / "nucleo/Looks.js").read_text(); i = l.index('["ref-capsula"'); b = l[i:l.index("}]", i)]
        for x in ['barraCara: "capsula"', 'sesionCara: "circulos"', 'lanzadorCara: "imagen"', "dockVisible: true",
                  'barraPosicion: "arriba"', "marcoPantalla: false", 'panelFondo: "panel"']:
            self.assertIn(x, b)


if __name__ == "__main__":
    unittest.main()
