"""Plantillas de color de apps (share/plantillas_apps.py): a dónde se escriben."""
import importlib, json, os, subprocess, sys, tempfile, unittest
from unittest import mock
from pathlib import Path

RAIZ = Path(__file__).resolve().parents[3]


class RutasDeSalida(unittest.TestCase):
    def cargar(self, casa, **env):
        # el entorno falso dura toda la prueba (ruta() mira las XDG_* al llamarla)
        p = mock.patch.dict(os.environ, {"HOME": casa, "PATH": "/usr/bin:/bin", **env}, clear=True); p.start(); self.addCleanup(p.stop)
        sys.path.insert(0, str(RAIZ / "share"))
        import plantillas_apps
        return importlib.reload(plantillas_apps)

    def test_xdg_sin_definir_va_a_su_sitio(self):
        with tempfile.TemporaryDirectory() as casa:
            P = self.cargar(casa)
            self.assertEqual(P.ruta("$XDG_CONFIG_HOME/bat/themes/n.tmTheme"), os.path.join(casa, ".config/bat/themes/n.tmTheme"))
            self.assertEqual(P.ruta("${XDG_DATA_HOME}/konsole/n.colorscheme"), os.path.join(casa, ".local/share/konsole/n.colorscheme"))
            self.assertEqual(P.ruta("~/.config/x"), os.path.join(casa, ".config/x"))

    def test_nada_fuera_de_casa_ni_relativo(self):
        with tempfile.TemporaryDirectory() as casa:
            P = self.cargar(casa)
            for mala in ("/etc/passwd", "~/../../etc/x", "rel/x", "$OTRA/x", "", None):
                self.assertIsNone(P.ruta(mala), mala)

    def test_aplicar_no_crea_carpetas_literales(self):
        with tempfile.TemporaryDirectory() as casa, tempfile.TemporaryDirectory() as cwd:
            d = Path(casa, ".local/share/irokai/plantillas-comunidad/bat"); d.mkdir(parents=True)
            (d / "template.toml").write_text('[templates.bat]\ninput_path = "t.tmTheme"\noutput_path = "$XDG_CONFIG_HOME/bat/themes/noctalia.tmTheme"\n')
            (d / "t.tmTheme").write_text("color {{colors.primary.default.hex}}\n")
            pal = Path(casa, "p.json"); pal.write_text(json.dumps({"dark": {"primary": "#123456", "surface": "#000000"}}))
            stub = Path(casa, "stub"); stub.mkdir(); (stub / "bat").write_text("#!/bin/sh\n"); (stub / "bat").chmod(0o755)
            r = subprocess.run([sys.executable, str(RAIZ / "share/plantillas_apps.py"), "aplicar", str(pal)], cwd=cwd, capture_output=True, text=True,
                               env={"HOME": casa, "PATH": f"{stub}:/usr/bin:/bin", "LANG": "C.UTF-8"})
            self.assertEqual(r.returncode, 0, r.stderr)
            self.assertEqual(os.listdir(cwd), [])                                             # nada de «$XDG_CONFIG_HOME/» aquí
            self.assertTrue(Path(casa, ".config/bat/themes/noctalia.tmTheme").exists(), r.stdout)



class VersionFijaYGanchos(unittest.TestCase):
    def setUp(self):
        sys.path.insert(0, str(RAIZ / "share"))
        import plantillas_apps
        self.P = plantillas_apps

    def test_nunca_main(self):
        self.assertNotIn("refs/heads", self.P.URL)
        self.assertRegex(self.P.COMMIT, r"^[0-9a-f]{40}$"); self.assertRegex(self.P.HUELLA, r"^[0-9a-f]{64}$")
        self.assertTrue(self.P.URL.endswith(self.P.COMMIT))

    def test_huella_distinta_no_toca_nada(self):
        with tempfile.TemporaryDirectory() as d:
            falso = Path(d, "x.tgz"); falso.write_bytes(b"no es lo esperado")
            dest = Path(d, "plantillas"); dest.mkdir(); (dest / "mia").write_text("sigue")
            with mock.patch.object(self.P, "DIR", str(dest)), mock.patch.object(self.P.urllib.request, "urlretrieve", lambda u, f: Path(f).write_bytes(falso.read_bytes())):
                self.assertIn("huella", self.P.descargar(forzar=True))
            self.assertEqual((dest / "mia").read_text(), "sigue")

    def test_restos_de_un_corte(self):
        """Un «.viejo» de una actualización cortada a medias hacía fallar todas las siguientes."""
        import hashlib, tarfile
        with tempfile.TemporaryDirectory() as d:
            nuevo = Path(d, "o", "community-templates-1"); nuevo.mkdir(parents=True); (nuevo / "a.txt").write_text("nueva")
            tgz = Path(d, "x.tgz")
            with tarfile.open(tgz, "w:gz") as t: t.add(nuevo, arcname=nuevo.name)
            dest = Path(d, "datos", "plantillas"); dest.mkdir(parents=True); (dest / "a.txt").write_text("vieja")
            resto = Path(str(dest) + ".viejo"); resto.mkdir(); (resto / "x").write_text("resto")
            with mock.patch.object(self.P, "DIR", str(dest)), mock.patch.object(self.P, "HUELLA", hashlib.sha256(tgz.read_bytes()).hexdigest()), \
                    mock.patch.object(self.P.urllib.request, "urlretrieve", lambda u, f: Path(f).write_bytes(tgz.read_bytes())):
                self.assertEqual(self.P.descargar(forzar=True), "descargado")
            self.assertEqual((dest / "a.txt").read_text(), "nueva")
            self.assertEqual(sorted(x.name for x in dest.parent.iterdir()), ["plantillas", "plantillas.viejo"])    # (nada nuevo suelto)

    def test_capturas_de_mpv_en_la_carpeta_del_sistema(self):
        import re
        t = (RAIZ / "install.sh").read_text()
        trozo = re.search(r'mkdir -p "\$CFG/mpv".*?\ndone < [^\n]*', t, re.S).group(0)
        with tempfile.TemporaryDirectory() as d:
            for _ in range(2):      # (la segunda vez ya existe: no se toca)
                subprocess.run(["bash", "-c", trozo], check=True, env={"PATH": os.environ["PATH"], "CFG": d, "PICS": "/home/x/Pictures", "IROKAI": str(RAIZ)})
            r = Path(d, "mpv/mpv.conf").read_text()
        o = (RAIZ / "config/mpv/mpv.conf").read_text()
        self.assertIn("\nscreenshot-directory=/home/x/Pictures/Capturas\n", r)
        self.assertEqual(len(r.splitlines()), len(o.splitlines()))

    def test_variables_de_la_plantilla(self):
        self.assertEqual(self.P.variables("bash '{{ config_dir }}/apply.sh' {{ mode }}", "/p/bat", "dark"), "bash '/p/bat/apply.sh' dark")
        self.assertEqual(self.P.variables("{{config_dir}}/x {{mode}}", "/q", "light"), "/q/x light")


if __name__ == "__main__":
    unittest.main()
