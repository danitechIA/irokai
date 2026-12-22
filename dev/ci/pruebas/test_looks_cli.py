"""«irokai apariencia» saca los looks de Looks.js: la lista escrita a mano se había quedado en 10 de 30."""
import os, pathlib, re, subprocess, tempfile, unittest
R = pathlib.Path(__file__).resolve().parents[3]


class LooksEnLaTerminal(unittest.TestCase):
    def irokai(self, *a):
        with tempfile.TemporaryDirectory() as d:
            e = {"HOME": d, "PATH": os.environ["PATH"], "LANG": "es_ES.UTF-8", "IROKAI_PRUEBAS": "1", "XDG_STATE_HOME": ""}
            return subprocess.run([str(R / "bin/irokai"), "apariencia", *a], env=e, capture_output=True, text=True, timeout=30)

    def test_salen_todos(self):
        js = re.findall(r'^    \["([a-z0-9-]+)", *"', (R / "shell/nucleo/Looks.js").read_text(), re.M)
        self.assertGreater(len(js), 25)
        lista = self.irokai("catalogo").stdout.splitlines()[0].split(": ", 1)[1].split()
        self.assertEqual(lista, js)

    def test_uno_que_no_existe(self):
        s = self.irokai("preset", "no-existe")
        self.assertNotEqual(s.returncode, 0); self.assertIn("orbita", s.stdout + s.stderr)

    def test_ningun_mensaje_lleva_la_lista_a_mano(self):
        for f in (R / "lib/irokai").glob("*.sh"):
            self.assertNotIn("muelle, islas", f.read_text(), f.name)


if __name__ == "__main__":
    unittest.main()
