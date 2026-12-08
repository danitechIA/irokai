"""Fondos originales con los colores de la paleta (share/fondo_generar.py)."""
import json, shutil, subprocess, sys, tempfile, unittest
from pathlib import Path

RAIZ = Path(__file__).resolve().parents[3]


@unittest.skipIf(not (shutil.which("magick") or shutil.which("convert")), "sin ImageMagick")
class FondoGenerar(unittest.TestCase):
    def test_cuatro_estilos_a_la_medida(self):
        with tempfile.TemporaryDirectory() as d:
            pal = Path(d) / "p.json"
            pal.write_text(json.dumps({"dark": {"surface": "#191724", "primary": "#c4a7e7", "secondary": "#ebbcba", "tertiary": "#9ccfd8"}}))
            for est in ("degradado", "aurora", "kanji", "noche", "ondas", "bokeh"):
                sal = Path(d) / f"{est}.png"
                r = subprocess.run([sys.executable, str(RAIZ / "share/fondo_generar.py"), str(pal), str(sal), est, "640", "360", "侍"],
                                   capture_output=True, text=True, timeout=60)
                self.assertEqual(r.returncode, 0, r.stderr)
                idf = subprocess.run([shutil.which("magick") or "identify", *(["identify"] if shutil.which("magick") else []), "-format", "%w %h %[fx:standard_deviation]", str(sal)],
                                     capture_output=True, text=True).stdout.split()
                self.assertEqual(idf[:2], ["640", "360"], est)
                self.assertGreater(float(idf[2]), 0.005, est + ": salió de un solo color")

    def test_kanji_sin_fuente_japonesa(self):
        sys.path.insert(0, str(RAIZ / "share"))
        import fondo_generar as g
        antes = g.fuente_japonesa
        g.fuente_japonesa = lambda: "/no/existe.ttf"          # la fuente no sirve: sale el degradado, sin error
        try:
            with tempfile.TemporaryDirectory() as d:
                sal = Path(d) / "k.png"
                g.generar(str(Path(d) / "nada.json"), str(sal), "kanji", 320, 200, "侍")
                self.assertTrue(sal.exists())
        finally:
            g.fuente_japonesa = antes

    def test_paleta_rota_no_rompe(self):
        with tempfile.TemporaryDirectory() as d:
            sal = Path(d) / "x.png"
            r = subprocess.run([sys.executable, str(RAIZ / "share/fondo_generar.py"), str(Path(d) / "no-existe.json"), str(sal), "degradado", "320", "200"],
                               capture_output=True, text=True, timeout=60)
            self.assertEqual(r.returncode, 0, r.stderr); self.assertTrue(sal.exists())


if __name__ == "__main__":
    unittest.main()
