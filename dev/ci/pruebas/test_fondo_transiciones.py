"""Fondo: cada transición del menú (Esquema.js) existe en Fundido.qml y el shader está compilado."""
import re, unittest, pathlib
SH = pathlib.Path(__file__).resolve().parents[3] / "shell"

class Transiciones(unittest.TestCase):
    def test_menu_y_shader(self):
        esq = (SH / "nucleo/Esquema.js").read_text(encoding="utf-8")
        linea = next(l for l in esq.splitlines() if 'k: "fondoTransicion"' in l)
        ops = re.findall(r'\["([a-z]+)", "', linea)
        fun = (SH / "modulos/fondo/Fundido.qml").read_text(encoding="utf-8")
        mascaras = re.findall(r'"([a-z]+)"', re.search(r"mascaras: \[(.*?)\]", fun, re.S).group(1))
        self.assertEqual(len(mascaras), 16, "el shader tiene los modos 1…16")
        for o in ops:
            if o not in ("variado", "ninguna", "fundido", "zoom", "deslizar"):
                self.assertIn(o, mascaras, o)
        self.assertIn("variado", ops)
        self.assertTrue((SH / "shaders/transicion.frag.qsb").exists(), "falta compilar transicion.frag.qsb")

if __name__ == "__main__":
    unittest.main()
