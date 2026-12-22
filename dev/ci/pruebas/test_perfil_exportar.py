"""«irokai perfil exportar» a un sitio donde no se puede escribir lo dice, falla y no deja la copia temporal por ahí."""
import os, pathlib, subprocess, tempfile, unittest
R = pathlib.Path(__file__).resolve().parents[3]


class Exportar(unittest.TestCase):
    def correr(self, destino):
        with tempfile.TemporaryDirectory() as d:
            casa = pathlib.Path(d); p = casa / ".config/irokai/perfiles/mio"; p.mkdir(parents=True); (casa / "tmp").mkdir()
            (p / "irokai.conf").write_text("SONIDOS=si\n"); (p / "escritorio.json").write_text("{}")
            e = {"HOME": d, "PATH": os.environ["PATH"], "LANG": "es_ES.UTF-8", "IROKAI_PRUEBAS": "1", "XDG_STATE_HOME": "", "TMPDIR": str(casa / "tmp")}
            s = subprocess.run([str(R / "bin/irokai"), "perfil", "exportar", "mio", destino.format(d)], env=e, capture_output=True, text=True, timeout=30)
            return s, (casa / "x.irokai").exists(), list((casa / "tmp").iterdir())

    def test_bien(self):
        s, hecho, restos = self.correr("{}/x.irokai")
        self.assertEqual(s.returncode, 0, s.stderr); self.assertTrue(hecho); self.assertEqual(restos, [])

    def test_sin_sitio(self):
        s, _, restos = self.correr("{}/no/existe/x.irokai")
        self.assertNotEqual(s.returncode, 0); self.assertIn("No se pudo escribir", s.stdout + s.stderr); self.assertEqual(restos, [])


if __name__ == "__main__":
    unittest.main()
