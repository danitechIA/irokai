"""Un Repeater no puede tener como modelo una lista con lecturas que cambian solas (CPU, red, posición de la música…):
cada lectura destruye y rehace todas sus piezas (1.500 en 20 s con el escritorio quieto, 22/12/2026). Se le da la longitud."""
import re, unittest
from pathlib import Path
SHELL = Path(__file__).resolve().parents[3] / "shell"
VIVO = re.compile(r"Sistema\.(cpu|ram|gpu|temperatura|bajada|subida|historial)|\.position\b")

class RepeaterVivo(unittest.TestCase):
    def test_modelos(self):
        for f in SHELL.rglob("*.qml"):
            for i, l in enumerate(f.read_text(encoding="utf-8").split("\n"), 1):
                m = re.search(r"\bmodel: (\[.*)", l)
                if m: self.assertIsNone(VIVO.search(m.group(1)), f"{f.relative_to(SHELL)}:{i}")

    def test_sistema(self):
        s = (SHELL / "modulos/widgets/SistemaW.qml").read_text(encoding="utf-8")
        self.assertEqual(s.count("raiz.medidas.length : 0"), 3)
        self.assertNotIn("? raiz.medidas : []", s)

if __name__ == "__main__": unittest.main()
