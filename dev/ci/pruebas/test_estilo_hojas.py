"""Perfil «Hojas»: barra de hojas, menú de apagar en cuadrante y lanzador con el fondo al lado."""
import re
import unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3] / "shell"


def bloque():
    l = (R / "nucleo/Looks.js").read_text(); i = l.index('["ref-hojas"')
    return l[i:l.index("}]", i)]


class EstiloHojas(unittest.TestCase):
    def test_barra_hojas(self):
        t = (R / "modulos/barra/BarraHojas.qml").read_text()
        self.assertIn("readonly property bool abajo", t)
        self.assertRegex(t, r"(?m)^BarraBase \{")   # window, registration, audio: BarraBase.qml
        for forma in ('"reves"', '"pildora"', '"colgada"', '"hoja"'):
            self.assertIn("forma: " + forma, t)
        self.assertNotIn("parent.parent", t)
        s = (R / "shell.qml").read_text()
        self.assertIn('Ajustes.a.barraCara === "hojas"', s)
        self.assertIn("BarraHojas {}", s)
        self.assertRegex(s, r"barraPropia:[^\n]*barraHojas")
        self.assertIn('["hojas", "Hojas', (R / "nucleo/Esquema.js").read_text())

    def test_sesion_cuadrante(self):
        t = (R / "modulos/sesion/Sesion_.qml").read_text()
        self.assertIn('readonly property bool cuadrante: Ajustes.a.sesionCara === "cuadrante"', t)
        self.assertIn("!panel.cuadrante", t)          # la fila de siempre se oculta
        self.assertIn('["cuadrante", "Cuadrante', (R / "nucleo/Esquema.js").read_text())

    def test_lanzador_imagen(self):
        t = (R / "modulos/lanzador/Lanzador.qml").read_text()
        self.assertIn('readonly property bool imagen: cara === "imagen"', t)
        self.assertIn("Fondo.actual", t)
        self.assertIn("sourceSize.width", t)           # el fondo, reducido: nada de cargarlo entero
        self.assertIn('["imagen", "Con el fondo', (R / "nucleo/Esquema.js").read_text())

    def test_look(self):
        b = bloque()
        for x in ['barraCara: "hojas"', 'sesionCara: "cuadrante"', 'lanzadorCara: "imagen"', 'barraPosicion: "arriba"',
                  "marcoPantalla: false", 'panelFondo: "panel"', 'climaCara: "elipse"']:
            self.assertIn(x, b)


if __name__ == "__main__":
    unittest.main()
