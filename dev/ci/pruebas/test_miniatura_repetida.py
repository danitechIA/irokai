"""a.png y a.jpg en la misma carpeta compartían miniatura: el selector enseñaba dos veces la misma (22/12/2026)."""
import json, os, shutil, subprocess, sys, tempfile, unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3]


@unittest.skipUnless(shutil.which("magick"), "hace falta ImageMagick")
class MiniaturaRepetida(unittest.TestCase):
    def setUp(self):
        t = tempfile.TemporaryDirectory(); self.addCleanup(t.cleanup); self.t = Path(t.name)
        self.w = self.t / "fondos"; self.m = self.t / ".cache/irokai/miniaturas"; (self.w / "x").mkdir(parents=True)
        self.env = dict(os.environ, HOME=str(self.t), XDG_CONFIG_HOME=str(self.t / ".config"))

    def imagen(self, n, color): subprocess.run(["magick", "-size", "960x540", f"xc:{color}", str(self.w / "x" / n)], check=True)

    def preparar(self): subprocess.run([sys.executable, str(R / "share/pantalla.py"), str(self.w), str(self.m), "480", "270", "--miniaturas"], check=True, env=self.env)

    def lista(self):
        o = subprocess.run([sys.executable, str(R / "share/fondos_lista.py"), str(self.w), str(self.m), ""], capture_output=True, text=True, env=self.env, check=True).stdout
        return {os.path.basename(x["o"]): x["m"] for x in json.loads(o)["fondos"]}

    def color(self, f): return subprocess.run(["magick", f, "-resize", "1x1!", "-format", "%[fx:int(255*r)] %[fx:int(255*b)]", "info:"], capture_output=True, text=True).stdout.split()

    def test_cada_una_la_suya(self):
        self.imagen("a.png", "red"); self.imagen("a.jpg", "blue"); self.preparar(); l = self.lista()
        self.assertGreater(int(self.color(l["a.png"])[0]), 200); self.assertGreater(int(self.color(l["a.jpg"])[1]), 200)
        # al borrar una, la otra no hereda su miniatura
        (self.w / "x/a.jpg").unlink(); self.preparar(); l = self.lista()
        self.assertGreater(int(self.color(l["a.png"])[0]), 200); self.assertEqual(sorted(p.name for p in (self.m / "x").iterdir()), ["a.png.jpg"])

    def test_las_de_la_3_0_se_aprovechan(self):
        self.imagen("b.png", "red"); (self.m / "x").mkdir(parents=True); v = self.m / "x/b.jpg"; v.write_bytes(b"hecha por la 3.0"); os.utime(v, (4e9, 4e9))
        self.assertEqual(self.lista()["b.png"], str(v))                 # mientras tanto se ve la de antes
        self.preparar(); self.assertEqual((self.m / "x/b.png.jpg").read_bytes(), b"hecha por la 3.0"); self.assertFalse(v.exists())

    def test_la_limpieza_no_se_las_lleva(self):
        self.imagen("a.png", "red"); self.imagen("a.jpg", "blue"); self.preparar(); (self.m / "x/borrada.png.jpg").write_bytes(b"x")
        o = subprocess.run([sys.executable, str(R / "share/limpiar_cache.py"), str(self.w), "--simular", "--lista"], capture_output=True, text=True, env=self.env).stdout
        self.assertIn("borrada.png.jpg", o); self.assertNotIn("a.png.jpg", o.replace("borrada.png.jpg", "")); self.assertTrue(o.rstrip().endswith("0.0") and "\n1 " in o)


if __name__ == "__main__":
    unittest.main()
