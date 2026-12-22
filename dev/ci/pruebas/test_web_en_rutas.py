"""La página inglesa vive en en/: todas las rutas de archivos suben un nivel, también la del tráiler (data-src-dialog)."""
import re, unittest
from pathlib import Path
F = Path(__file__).resolve().parents[3] / "marketing/herramientas/web_en.py"

@unittest.skipUnless(F.exists(), "sin la web (repo público)")
class Rutas(unittest.TestCase):
    def test_todas(self):
        patron, cambio = re.search(r'''re\.sub\(r'(.*?)', r"(.*?)", t\)''', next(l for l in F.read_text(encoding="utf-8").split("\n") if "data-src-dialog" in l)).groups()
        for a in ("src", "href", "poster", "data-src", "data-src-dialog"):
            self.assertEqual(re.sub(patron, cambio, f'<x {a}="media/a.mp4">'), f'<x {a}="../media/a.mp4">')
        self.assertEqual(re.sub(patron, cambio, '<a href="https://x.y">'), '<a href="https://x.y">')

if __name__ == "__main__": unittest.main()
