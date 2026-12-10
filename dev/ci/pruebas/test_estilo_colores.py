"""Perfil «Colores»: barra de lado a lado con cada pieza de su color y apagar con iconos sueltos."""
import unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3] / "shell"


class EstiloColores(unittest.TestCase):
    def test_barra_colores(self):
        t = (R / "modulos/barra/BarraColores.qml").read_text()
        self.assertIn("readonly property bool abajo", t)
        self.assertRegex(t, r"(?m)^BarraBase \{")   # window, registration, audio: BarraBase.qml
        for color in ('"#ff7a93"', '"#b9f27c"', '"#bb9af7"', '"#cc3436"'):   # rosa, verde de la hora, morado del volumen, rojo de apagar
            self.assertIn(color, t)
        self.assertIn("ws.toplevels.values", t)            # los iconos de las apps de cada escritorio
        self.assertNotIn("parent.parent", t)
        s = (R / "shell.qml").read_text()
        self.assertIn('Ajustes.a.barraCara === "colores"', s)
        self.assertIn("BarraColores {}", s)
        self.assertRegex(s, r"barraPropia:[^\n]*barraColores")
        self.assertIn('["colores", "Colores', (R / "nucleo/Esquema.js").read_text())

    def test_sesion_iconos(self):
        t = (R / "modulos/sesion/Sesion_.qml").read_text()
        self.assertIn('readonly property bool iconos: Ajustes.a.sesionCara === "iconos"', t)
        self.assertIn("readonly property bool enCirculos: circulos || iconos", t)
        self.assertIn('["iconos", "Iconos sueltos', (R / "nucleo/Esquema.js").read_text())

    def test_look(self):
        l = (R / "nucleo/Looks.js").read_text(); i = l.index('["ref-colores"'); b = l[i:l.index("}]", i)]
        for x in ['barraCara: "colores"', 'sesionCara: "iconos"', 'lanzadorCara: "lista"', 'barraPosicion: "arriba"',
                  "marcoPantalla: false", 'panelFondo: "panel"']:
            self.assertIn(x, b)


if __name__ == "__main__":
    unittest.main()
