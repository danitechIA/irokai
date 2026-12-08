"""Lanzador: buscar en internet con el buscador elegido (ajuste buscadorWeb; antes siempre DuckDuckGo)."""
import shutil, subprocess, unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3] / "shell"


class BuscadorWeb(unittest.TestCase):
    @unittest.skipUnless(shutil.which("node"), "sin node")
    def test_urls(self):
        js = ("const src = require('fs').readFileSync(%r, 'utf8').replace('.pragma library', '');"
              "const W = new Function(src + '; return { url, nombre }')();"
              "console.log([W.url('google', 'gato & perro'), W.url('raro', 'x'), W.nombre('brave')].join('|'))") % str(R / "modulos/lanzador/Web.js")
        r = subprocess.run(["node", "-e", js], capture_output=True, text=True, check=True).stdout.strip().split("|")
        self.assertEqual(r, ["https://www.google.com/search?q=gato%20%26%20perro", "https://duckduckgo.com/?q=x", "Brave"])

    def test_lanzador_y_esquema(self):
        l = (R / "modulos/lanzador/Lanzador.qml").read_text(encoding="utf-8")
        self.assertNotIn("duckduckgo.com", l)
        self.assertEqual(l.count("Web.url(Ajustes.a.buscadorWeb, panel.q)"), 2)
        self.assertIn('k: "buscadorWeb", p: "ajustes"', (R / "nucleo/Esquema.js").read_text(encoding="utf-8"))


if __name__ == "__main__":
    unittest.main()
