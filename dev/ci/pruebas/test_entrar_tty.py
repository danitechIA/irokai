"""Arch mínimo sin pantalla de inicio de sesión (08/12/2026): tras instalar, nada arrancaba Hyprland. share/entrar_tty.sh
lo arranca al entrar en la TTY 1 (bash y fish, sin «exec»: si falla, se vuelve a la terminal) y uninstall.sh lo quita."""
import os, subprocess, tempfile, unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3]
S = R / "share/entrar_tty.sh"


class EntrarTty(unittest.TestCase):
    def setUp(self):
        self.h = Path(tempfile.mkdtemp())
        (self.h / ".bash_profile").write_text("# lo mío\nexport A=1\n")
        self.env = {"PATH": os.environ["PATH"], "HOME": str(self.h)}

    def sh(self, *a, **env):
        return subprocess.run(["bash", str(S), *a, str(self.h)], capture_output=True, text=True, env={**self.env, **env})

    def test_activar_y_quitar(self):
        for _ in range(2):                       # dos veces: no se duplica
            self.assertEqual(self.sh("activar").returncode, 0)
        b = (self.h / ".bash_profile").read_text()
        self.assertEqual(b.count("uwsm start -g -1 hyprland.desktop"), 1)
        self.assertIn("may-start -g 0 ", b)      # openSUSE sin pantalla de inicio arranca en modo texto: uwsm se negaba a empezar (22/12/2026)
        self.assertNotIn("exec uwsm", b)
        f = (self.h / ".config/fish/conf.d/irokai-tty.fish").read_text()
        self.assertIn("/dev/tty1", f); self.assertNotIn("exec", f)
        r = subprocess.run(["bash", "-n", str(self.h / ".bash_profile")]); self.assertEqual(r.returncode, 0)
        self.sh("quitar")
        self.assertEqual((self.h / ".bash_profile").read_text(), "# lo mío\nexport A=1\n\n")
        self.assertFalse((self.h / ".config/fish/conf.d/irokai-tty.fish").exists())

    def test_no_tapa_el_profile_de_debian(self):
        """22/12/2026, Debian en una máquina virtual: el .bash_profile nuevo tapaba .profile y «irokai» no se encontraba."""
        b, p = self.h / ".bash_profile", self.h / ".profile"
        b.unlink(); p.write_text("export DE_PROFILE=1\n")
        self.sh("activar"); self.sh("activar")
        r = subprocess.run(["bash", "-c", ". ~/.bash_profile; echo $DE_PROFILE"], capture_output=True, text=True, stdin=subprocess.DEVNULL, env=self.env)
        self.assertEqual(r.stdout.strip(), "1")
        self.sh("quitar"); self.assertFalse(b.exists()); self.assertTrue(p.exists())

    def test_hay_pantalla(self):
        self.assertEqual(self.sh("hay-pantalla", IROKAI_DM="si").returncode, 0)
        self.assertNotEqual(self.sh("hay-pantalla", IROKAI_DM="no").returncode, 0)

    def test_instalador_y_desinstalador_lo_usan(self):
        self.assertIn("entrar_tty.sh\" activar", (R / "install.sh").read_text())
        self.assertIn("entrar_tty.sh\" quitar", (R / "uninstall.sh").read_text())


if __name__ == "__main__":
    unittest.main()
