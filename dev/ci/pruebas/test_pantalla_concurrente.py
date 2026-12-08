"""share/pantalla.py: varios procesos creando la misma copia a tamaño de pantalla a la vez (la sincronización del arranque
y Super+N) ya no mezclan sus bytes (antes compartían el nombre temporal: copia «a medias» para siempre), no dejan
temporales y el enlace simbólico no falla si otro lo creó antes."""
import os, shutil, subprocess, sys, tempfile, unittest
from pathlib import Path

SCRIPT = Path(__file__).resolve().parents[3] / "share/pantalla.py"


@unittest.skipUnless(shutil.which("magick"), "sin ImageMagick")
class PantallaConcurrente(unittest.TestCase):
    def _a_la_vez(self, ancho, alto, n=6):
        t = tempfile.mkdtemp(); self.addCleanup(shutil.rmtree, t)
        orig, dest = os.path.join(t, "w"), os.path.join(t, "p")
        os.makedirs(os.path.join(orig, "calma"))
        src = os.path.join(orig, "calma", "uno.jpg")
        subprocess.run(["magick", "-size", f"{ancho}x{alto}", "plasma:", src], check=True)
        ps = [subprocess.Popen([sys.executable, str(SCRIPT), orig, dest, "1280", "720", src], stderr=subprocess.PIPE, text=True) for _ in range(n)]
        errores = [p.communicate()[1] for p in ps]
        self.assertTrue(all(p.returncode == 0 for p in ps), errores)
        dst = os.path.join(dest, "calma", "uno.jpg")
        self.assertTrue(os.path.exists(dst))
        r = subprocess.run(["magick", "identify", "-regard-warnings", dst], capture_output=True, text=True)
        self.assertEqual(r.returncode, 0, r.stderr)                         # imagen entera, sin bytes mezclados
        self.assertEqual([f for f in os.listdir(os.path.join(dest, "calma")) if ".tmp." in f], [])
        return r.stdout

    def test_grande(self):
        self.assertIn("1280x720", self._a_la_vez(2560, 1440))

    def test_pequena_enlace(self):
        self._a_la_vez(800, 450)                                           # cabe: enlace simbólico, sin FileExistsError

    def test_la_limpieza_no_toca_temporales(self):
        self.assertIn('if ".tmp." in f:', SCRIPT.read_text(encoding="utf-8"))


if __name__ == "__main__":
    unittest.main()
