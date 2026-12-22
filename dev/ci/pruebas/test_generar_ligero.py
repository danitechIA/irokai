"""Fondos generados ligeros (04/12/2026): en 8 bits y sin alfa (con el grano salían en RGBA de 16 bits, 15 MB cada uno) y
con su miniatura al momento (sin ella el selector decodificaba el original entero en cada apertura)."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from fuente_cli import cli, cli_shell  # noqa: E402
import os, shutil, subprocess, sys, tempfile, unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3]


class GenerarLigero(unittest.TestCase):
    def test_ocho_bits(self):
        g = (R / "share/fondo_generar.py").read_text(encoding="utf-8")
        self.assertIn('"-alpha", "off", "-depth", "8", "-quality", "92", salida]', g)

    def test_miniatura_al_generar(self):
        b = cli()
        self.assertIn('python3 "$SHARE/pantalla.py" "$WALLS" "$CACHE/miniaturas" 480 270 --miniaturas "$f"', b)

    @unittest.skipUnless(shutil.which("magick"), "sin ImageMagick")
    def test_miniatura_de_un_solo_archivo(self):
        with tempfile.TemporaryDirectory() as t:
            w, m = Path(t, "w/gen"), Path(t, "mini")
            w.mkdir(parents=True)
            for n in ("a", "b"):
                subprocess.run(["magick", "-size", "1920x1080", "xc:#336699", str(w / f"{n}.png")], check=True)
            subprocess.run([sys.executable, str(R / "share/pantalla.py"), str(w.parent), str(m), "480", "270", "--miniaturas", str(w / "a.png")], check=True)
            self.assertTrue((m / "gen/a.png.jpg").exists())
            self.assertFalse((m / "gen/b.png.jpg").exists())       # solo la pedida


if __name__ == "__main__":
    unittest.main()
