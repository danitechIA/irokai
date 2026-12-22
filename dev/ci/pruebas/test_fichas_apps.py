"""22/12/2026: «Añadir una app al inicio» y Super+W no veían las apps de Flatpak ni de otras carpetas de la distro (cada uno leía
las fichas .desktop a su manera). Ahora leen todos de share/fichas.py."""
import json, os, subprocess, sys, tempfile, unittest
from pathlib import Path
REPO = Path(__file__).resolve().parents[3]


class Fichas(unittest.TestCase):
    def setUp(self):
        t = tempfile.TemporaryDirectory(); self.addCleanup(t.cleanup); self.t = Path(t.name)
        self.env = {"HOME": t.name, "PATH": "/usr/bin:/bin", "XDG_DATA_DIRS": f"{t.name}/nix/share/:{t.name}/usr/share", "LANG": "es_ES.UTF-8", "XDG_CURRENT_DESKTOP": "sway"}
        self.ficha(".local/share/flatpak/exports/share", "com.spotify.Client", "Spotify", "Name[es]=Espotifai\nName[pt]=Pt\nName[pt_BR]=Brasil\n")
        self.ficha("nix/share", "nix", "Nix app"); self.ficha("usr/share", "ayuda", "Ayudante", "NoDisplay=true\n")
        self.ficha("usr/share", "tapada", "Del sistema"); self.ficha(".local/share", "tapada", "Mía"); self.ficha(".local/share", "quitada", "X", "Hidden=true\n")
        self.ficha("usr/share", "quitada", "X")

    def ficha(self, base, id_, nombre, mas="", sub="applications"):
        d = self.t / base / sub; d.mkdir(parents=True, exist_ok=True)
        (d / f"{id_}.desktop").write_text(f"[Desktop Entry]\nType=Application\nName={nombre}\n{mas}Exec=x\nCategories=A;\n[Desktop Action n]\nName=No\n")

    def py(self, *a, **env):
        r = subprocess.run([sys.executable, str(REPO / "share" / a[0]), *a[1:]], capture_output=True, text=True, env={**self.env, **env})
        self.assertEqual(r.returncode, 0, r.stderr); return r.stdout

    def test_flatpak_y_otras_carpetas(self):
        self.assertEqual([a["nombre"] for a in json.loads(self.py("arranque.py", "apps"))], ["Espotifai", "Mía", "Nix app"])
        self.assertEqual([a["n"] for a in json.loads(self.py("apps.py"))], ["Espotifai", "Mía", "Nix app"])

    def test_variante_del_idioma(self):
        self.assertIn("Brasil", self.py("apps.py", LANG="pt_BR.UTF-8")); self.assertIn("Pt", self.py("apps.py", LC_ALL="pt_PT.UTF-8"))
        self.assertIn("Spotify", self.py("apps.py", LANG="C"))

    def test_anadir_flatpak_al_inicio(self):
        self.assertIn("Espotifai", self.py("arranque.py", "anadir", "com.spotify.Client.desktop"))
        self.assertIn("X-Irokai-Anadida=true", (self.t / ".config/autostart/com.spotify.Client.desktop").read_text())

    def test_solo_las_de_este_escritorio(self):
        for n, l in (("a-sway", "OnlyShowIn=sway;\n"), ("a-kde", "OnlyShowIn=KDE;\n"), ("no-sway", "NotShowIn=Sway;\n")): self.ficha("etc", n, n, l, "auto")
        noms = lambda **e: {i["nombre"] for i in json.loads(self.py("arranque.py", "listar", IROKAI_XDG_SISTEMA=str(self.t / "etc/auto"), **e)) if i["origen"] == "App"}
        self.assertEqual(noms(), {"a-sway"}); self.assertEqual(noms(XDG_CURRENT_DESKTOP="Hyprland"), {"no-sway"})

    def test_misma_lista_en_bash(self):
        r = subprocess.run(["bash", "-c", f'source <(sed -n "/^ruta_desktop()/,/^}}/p" {REPO}/lib/irokai/80-menu.sh); ruta_desktop com.spotify.Client; ruta_desktop nix; ruta_desktop tapada'],
                           capture_output=True, text=True, env=self.env).stdout.split()
        self.assertEqual(len(r), 3); self.assertIn("flatpak", r[0]); self.assertIn("/.local/share/applications/", r[2])


if __name__ == "__main__": unittest.main()
