"""Lanzadores de las apps ligeras: no se pisa el que te has hecho tú, y se busca la app fuera de /usr/share."""
import os, shutil, subprocess, tempfile, unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3]
MODOS = (R / "lib/irokai/60-modes.sh").read_text(encoding="utf-8")


def funcion(n):
    i = MODOS.index("\n" + n + "() {") + 1
    return MODOS[i:MODOS.index("\n}\n", i) + 3]


class AppsLigeras(unittest.TestCase):
    def setUp(self):
        self.t = Path(tempfile.mkdtemp(prefix="irokai-ligeras-")); self.addCleanup(shutil.rmtree, self.t, True)
        self.mias = self.t / "casa/.local/share/applications"; self.mias.mkdir(parents=True)
        self.sis = self.t / "nix/share/applications"; self.sis.mkdir(parents=True)
        for app, ex in (("zz-uno", "/usr/bin/zz-uno --x %F"), ("zz-dos", "zz-dos"), ("zz-tres", "/opt/otro-nombre %U")):
            (self.sis / f"{app}.desktop").write_text(f"[Desktop Entry]\nName={app}\nExec={ex}\n")

    def poner(self, si):
        guion = ("escritorio_nvidia() { return 1; }; solo_integrada_env() { echo 'env I=1'; }; update-desktop-database() { :; }\n"
                 "SIN_NVIDIA='env N=1'; APPS_LIGERAS='zz-uno:zz-uno zz-dos zz-tres zz-nada'; APPS_CHROMIUM=''\n"
                 + funcion("lanzador_del_sistema") + funcion("apps_ligeras") + f"apps_ligeras {si}\n")
        r = subprocess.run(["bash", "-c", guion], capture_output=True, text=True, timeout=20,
                           env={**os.environ, "HOME": str(self.t / "casa"), "XDG_DATA_DIRS": f"{self.t / 'nix/share'}:/usr/share"})
        self.assertEqual((r.returncode, r.stderr), (0, ""))

    def test_pone_y_quita(self):
        self.poner("si"); self.poner("si")                       # dos veces: igual
        self.assertEqual(sorted(p.name for p in self.mias.iterdir()), ["zz-dos.desktop", "zz-uno.desktop"])   # «tres» no cambia: sin copia
        self.assertIn("Exec=env I=1 zz-uno --x %F", (self.mias / "zz-uno.desktop").read_text())
        self.assertIn("Exec=env N=1 zz-dos\n", (self.mias / "zz-dos.desktop").read_text())
        self.poner("no"); self.assertEqual(list(self.mias.iterdir()), [])

    def test_no_toca_el_tuyo(self):
        mio = "[Desktop Entry]\nName=Mi app\nExec=zz-uno --mio\n"; (self.mias / "zz-uno.desktop").write_text(mio)
        for x in ("si", "no"):
            self.poner(x); self.assertEqual((self.mias / "zz-uno.desktop").read_text(), mio)


if __name__ == "__main__":
    unittest.main()
