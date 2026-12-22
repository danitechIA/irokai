"""«irokai modo» a secas solo consulta: borraba la marca de GameMode y el modo juego se quedaba puesto al cerrar el juego.
Y lo que cambia fuera de Arch: el grupo del límite de batería y la carpeta de Vesktop en Flatpak."""
import os, pathlib, subprocess, tempfile, unittest
R = pathlib.Path(__file__).resolve().parents[3]


class Modo(unittest.TestCase):
    def test_consultar_no_toca_la_marca(self):
        with tempfile.TemporaryDirectory() as d:
            e = pathlib.Path(d, ".local/state/irokai"); e.mkdir(parents=True)
            (e / "modo").write_text("juego\n"); (e / ".modo-auto").touch()
            amb = {"HOME": d, "PATH": os.environ["PATH"], "LANG": "es_ES.UTF-8", "IROKAI_PRUEBAS": "1", "XDG_STATE_HOME": ""}
            for args in ([], ["loquesea"]):
                s = subprocess.run([str(R / "bin/irokai"), "modo", *args], env=amb, capture_output=True, text=True, timeout=30)
                self.assertIn("juego", s.stdout, s.stderr)
                self.assertTrue((e / ".modo-auto").exists()); self.assertEqual((e / "modo").read_text(), "juego\n")


class FueraDeArch(unittest.TestCase):
    def bash(self, orden):
        s = subprocess.run(["bash", "-c", orden], capture_output=True, text=True, timeout=10, cwd=R)
        self.assertEqual(s.stderr, ""); return s.stdout.split()

    def test_grupo_de_la_bateria(self):
        t = (R / "lib/irokai/70-devices.sh").read_text(); f = t[t.index("bateria_grupo()"):t.index("BATERIA_REGLA=")]
        id_ = 'id() { [ "$1" = -nG ] && echo "%s" || echo ana; }\n'
        for grupos, sale in (("ana wheel video", "wheel"), ("ana adm sudo", "sudo"), ("ana sudoku", "ana")):
            self.assertEqual(self.bash(id_ % grupos + f + "bateria_grupo"), [sale])
        self.assertNotIn("chgrp wheel", t)

    def test_carpeta_de_vesktop(self):
        t = (R / "lib/irokai/30-hyprland.sh").read_text(); f = t[t.index("VESKTOP_FLATPAK="):t.index("vesktop_tema()")]
        with tempfile.TemporaryDirectory() as d:
            base = f'HOME={d}; CFG={d}/.config; tiene() {{ [ "$HAY" = si ]; }}\n' + f
            self.assertEqual(self.bash("HAY=no; " + base + "vesktop_carpeta"), [d + "/.config/vesktop"])
            os.makedirs(d + "/.var/app/dev.vencord.Vesktop")
            self.assertEqual(self.bash("HAY=no; " + base + "vesktop_carpeta"), [d + "/.var/app/dev.vencord.Vesktop/config/vesktop"])
            self.assertEqual(self.bash("HAY=si; " + base + "vesktop_carpeta"), [d + "/.config/vesktop"])


if __name__ == "__main__":
    unittest.main()
