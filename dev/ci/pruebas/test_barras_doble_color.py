"""Music bars in two colours (11/12/2026): each half with its own palette colour, as one can put together with two
widgets side by side. "doble" = principal | secundario, "doble-terciario" = principal | terciario."""
import unittest, pathlib
R = pathlib.Path(__file__).resolve().parents[3] / "shell/modulos/widgets"


class BarrasDobleColor(unittest.TestCase):
    def test_en_el_catalogo(self):
        c = (R / "Catalogo.js").read_text()
        self.assertIn('["doble", "Doble: principal | secundario"]', c)
        self.assertIn('["doble-terciario", "Doble: principal | terciario"]', c)

    def test_cada_mitad_su_color(self):
        b = (R / "Barras.qml").read_text()
        self.assertIn('if (doble) return t < 0.5 ? Paleta.acento : color === "doble" ? Paleta.secundario : Paleta.terciario', b)
        self.assertIn('raiz.color === "arcoiris" || raiz.doble', b)


if __name__ == "__main__":
    unittest.main()
