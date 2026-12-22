"""«paleta lista» con un archivo roto en medio, y «estilo nuevo» sin pisar uno que ya existe."""
import json, os, subprocess, tempfile, unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3]


class Lista(unittest.TestCase):
    def setUp(self):
        t = tempfile.TemporaryDirectory(prefix="irokai-pal-"); self.addCleanup(t.cleanup); self.t = Path(t.name)

    def irokai(self, *a):
        return subprocess.run(["bash", str(R / "bin/irokai"), *a], capture_output=True, text=True, timeout=40,
                              env={"HOME": str(self.t), "PATH": os.environ["PATH"], "LANG": "es_ES.UTF-8", "IROKAI_PRUEBAS": "1"})

    def test_un_archivo_roto_no_esconde_los_demas(self):
        d = self.t / ".config/irokai/paletas"; d.mkdir(parents=True)
        (d / "a-rota.json").write_text("{"); (d / "lista.json").write_text("[1]"); (d / "Borrador.json").write_text("{}")
        (d / "zeta.json").write_text(json.dumps({"nombre": "Mi\tzeta", "dark": {"primary": "#112233", "surface": "#000000", "tertiary": "#445566"}}))
        l = [x.split("\t") for x in self.irokai("paleta", "lista").stdout.splitlines()]
        self.assertEqual({len(x) for x in l}, {7}); ids = [x[0] for x in l]
        self.assertEqual(ids[0], "fondo"); self.assertEqual(ids[-1], "zeta"); self.assertEqual(l[-1][1:4], ["Mi zeta", "tuya", "#112233"])
        self.assertGreaterEqual(len(ids), 20); self.assertFalse({"a-rota", "lista", "Borrador"} & set(ids))

    def test_estilo_nuevo_no_pisa(self):
        self.assertEqual(self.irokai("estilo", "nuevo", "mia").returncode, 0)
        f = self.t / ".config/irokai/estilos/mia.conf"; f.write_text(f.read_text() + "# mío\n")
        r = self.irokai("estilo", "nuevo", "mia"); self.assertNotEqual(r.returncode, 0); self.assertIn("Ya existe", r.stdout + r.stderr)
        self.assertIn("# mío", f.read_text())


if __name__ == "__main__":
    unittest.main()
