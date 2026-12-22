"""Centro, tarjeta «Ahora»: el texto va sobre el fondo de pantalla. Con uno claro (manga) no se leía ni el texto ni
«Fondo al azar»: la mitad izquierda tiene que ser casi opaca y el botón llevar su propia base."""
import re, unittest
from pathlib import Path

QML = Path(__file__).resolve().parents[3] / "shell/modulos/centro/CentroPanel.qml"


class AhoraLegible(unittest.TestCase):
    def setUp(self):
        t = QML.read_text(encoding="utf-8")
        i = t.index("// Home: current state")
        self.t = t[i:t.index("S.Centro.d.actualizacion", i)]

    def test_degradado(self):
        paradas = [(float(p), float(a)) for p, a in
                   re.findall(r"position: ([\d.]+); color: Paleta\.alfa\(Paleta\.negro, ([\d.]+)\)", self.t)]
        self.assertGreaterEqual(len(paradas), 3)
        self.assertTrue(any(p >= 0.4 and a >= 0.85 for p, a in paradas), paradas)
        self.assertLessEqual(paradas[-1][1], 0.2)          # the picture is still seen on the right

    def test_boton_con_base(self):
        boton = self.t[self.t.index("Fondo al azar"):]
        self.assertRegex(boton, r"Rectangle \{ z: -1;.*Paleta\.alfa\(Paleta\.negro, 0\.[89]")


if __name__ == "__main__":
    unittest.main()
