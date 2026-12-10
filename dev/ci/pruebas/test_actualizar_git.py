"""Repo público (08/12/2026): quien instala con «git clone» actualiza con «irokai actualizar irokai» (git, solo avance
rápido) y vuelve atrás con «irokai actualizar volver». Las copias de desarrollo (otro origin) siguen sin tocarse."""
import os, shutil, subprocess, tempfile, unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3]


def git(d, *a):
    return subprocess.run(["git", "-C", str(d), *a], capture_output=True, text=True, check=True).stdout.strip()


class ActualizarGit(unittest.TestCase):
    def setUp(self):
        self.t = Path(tempfile.mkdtemp())
        self.origen = self.t / "danitechIA" / "irokai"
        (self.origen / "bin").mkdir(parents=True); (self.origen / "share").mkdir()
        shutil.copy(R / "bin/irokai", self.origen / "bin/irokai")
        shutil.copytree(R / "lib", self.origen / "lib")          # the CLI modules bin/irokai loads
        (self.origen / "share/tienda.conf").write_text('TIENDA_URL="http://127.0.0.1:9"\n')
        (self.origen / "VERSION").write_text("3.0.0\n")
        git(self.t, "init", "-q", "-b", "main", str(self.origen))
        for c in (("user.email", "p@p"), ("user.name", "p")): git(self.origen, "config", *c)
        git(self.origen, "add", "-A"); git(self.origen, "commit", "-qm", "uno")
        self.home = self.t / "home"; self.home.mkdir()
        self.inst = self.home / "irokai"
        subprocess.run(["git", "clone", "-q", str(self.origen), str(self.inst)], check=True)
        # el clon tiene que apuntar a «…/danitechIA/irokai», como el de GitHub
        self.assertTrue(git(self.inst, "remote", "get-url", "origin").endswith("danitechIA/irokai"))

    def tearDown(self):
        shutil.rmtree(self.t, ignore_errors=True)

    def irokai(self, *a):
        env = {"HOME": str(self.home), "PATH": os.environ["PATH"], "IROKAI_PRUEBAS": "1", "LANG": "C.UTF-8"}
        return subprocess.run(["bash", str(self.inst / "bin/irokai"), *a], capture_output=True, text=True,
                              env=env, stdin=subprocess.DEVNULL, timeout=120)

    def nueva(self, v):
        (self.origen / "VERSION").write_text(v + "\n"); git(self.origen, "commit", "-qam", v)

    def test_actualiza_y_vuelve(self):
        self.nueva("3.0.1")
        r = self.irokai("actualizar", "irokai")
        self.assertEqual((self.inst / "VERSION").read_text().strip(), "3.0.1", r.stdout + r.stderr)
        self.assertIn("actualizado a 3.0.1", r.stdout)
        r = self.irokai("actualizar", "volver")
        self.assertEqual((self.inst / "VERSION").read_text().strip(), "3.0.0", r.stdout + r.stderr)
        self.assertIn("Vuelta a Irokai 3.0.0", r.stdout)

    def test_al_dia(self):
        r = self.irokai("actualizar", "irokai")
        self.assertIn("es la última versión", r.stdout, r.stdout + r.stderr)

    def test_no_pisa_cambios_propios(self):
        self.nueva("3.0.1")
        (self.inst / "VERSION").write_text("mío\n")
        r = self.irokai("actualizar", "irokai")
        self.assertNotEqual(r.returncode, 0); self.assertIn("Has cambiado archivos", r.stdout + r.stderr)
        self.assertEqual((self.inst / "VERSION").read_text(), "mío\n")

    def test_copia_de_desarrollo_no_usa_git_solo(self):
        git(self.inst, "remote", "set-url", "origin", "https://github.com/alguien/irokai-shell.git")
        self.nueva("3.0.1")
        r = self.irokai("actualizar", "irokai", "/no/existe.zip")
        self.assertNotEqual(r.returncode, 0)
        self.assertEqual((self.inst / "VERSION").read_text().strip(), "3.0.0")


if __name__ == "__main__":
    unittest.main()
