"""En español los decimales van con coma («2,3 GB», «1,5 MB/s»); en inglés, con punto. Lo decide solo Idioma.decimal()."""
import re, unittest
from pathlib import Path
R = Path(__file__).resolve().parents[3] / "shell"

class Decimales(unittest.TestCase):
    def test_nadie_ensena_un_toFixed_a_pelo(self):
        malos = []
        for f in R.rglob("*.qml"):
            if f.name in ("Idioma.qml", "Panel.qml", "Pantalla.qml"): continue   # la función, un mensaje de depuración y un shader
            for l in f.read_text(encoding="utf-8").split("\n"):
                if re.search(r"toFixed\((?!0\))", l): malos.append(f"{f.name}: {l.strip()[:100]}")
        self.assertEqual([], malos)

    def test_coma_y_punto(self):
        s = (R / "nucleo/Idioma.qml").read_text(encoding="utf-8")
        self.assertIn('return ingles ? s : s.replace(".", ",")', s)

if __name__ == "__main__": unittest.main()
