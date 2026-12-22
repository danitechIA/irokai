"""Ayudantes de share/: descargas cortadas, imágenes dañadas, estéticas compartidas, atajos y saludo de la terminal."""
import importlib.util, json, os, shutil, subprocess, sys, tempfile, unittest
from pathlib import Path
from unittest import mock

R = Path(__file__).resolve().parents[3]; S = R / "share"


def modulo(n):
    sys.path.insert(0, str(S))
    e = importlib.util.spec_from_file_location(n, S / f"{n}.py"); m = importlib.util.module_from_spec(e); e.loader.exec_module(m); return m


class Base(unittest.TestCase):
    def setUp(self):
        self._t = tempfile.TemporaryDirectory(); self.addCleanup(self._t.cleanup); self.t = Path(self._t.name)
        self.env = {**os.environ, "HOME": str(self.t)}


class Discord(Base):
    def test_una_descarga_cortada_no_deja_el_tema_vacio(self):
        m = modulo("vesktop_tema"); css = "@import url('https://ejemplo.invalid/a.css');"
        class Corta:
            def __enter__(self): return self
            def __exit__(self, *a): return False
            def read(self): raise OSError("cortada")
        with mock.patch("urllib.request.urlopen", return_value=Corta()):
            self.assertEqual(m.incrustar_imports(css, str(self.t)), css)
        self.assertEqual(list(self.t.iterdir()), [])

    def test_respeta_los_otros_temas_del_usuario(self):
        m = modulo("vesktop_tema"); v = self.t / "vesktop"; (v / "settings").mkdir(parents=True)
        o = self.t / "tema.css"; o.write_text(":root { --a: #112233; }"); a = v / "settings/settings.json"
        a.write_text(json.dumps({"enabledThemes": ["otro.css"]})); m.main(str(o), str(v))
        self.assertEqual(json.loads(a.read_text())["enabledThemes"], ["noctalia.theme.css"])
        a.write_text(json.dumps({"enabledThemes": ["noctalia.theme.css", "mio.css"], "useQuickCss": True})); m.main(str(o), str(v))
        self.assertEqual(json.loads(a.read_text())["enabledThemes"], ["noctalia.theme.css", "mio.css"])


class Esteticas(Base):
    def test_al_compartir_viajan_el_kanji_y_fija(self):
        m = modulo("esteticas_compartir")
        d, fuera = m.filtrar((S / "estilos/nord.conf").read_text())
        self.assertEqual((d["KANJI"], d["FIJA"]), ("氷", "si")); self.assertEqual(fuera, [])
        self.assertNotIn("FIJA", m.filtrar('FIJA="quizá"')[0]); self.assertNotIn("KANJI", m.filtrar('KANJI="$(id)"')[0])


@unittest.skipUnless(shutil.which("magick"), "falta magick")
class Colores(Base):
    def test_una_imagen_rota_no_deja_sin_color_a_las_demas(self):
        subprocess.run(["magick", "-size", "64x36", "xc:#d02020", self.t / "roja.png"], check=True); (self.t / "rota.png").write_text("no soy una imagen")
        d = json.dumps({"fondos": [{"o": str(self.t / n)} for n in ("rota.png", "roja.png")]})
        orden = [sys.executable, S / "colores_fondos.py", "-"]
        self.assertEqual(subprocess.run(orden, input=d, text=True, capture_output=True, env=self.env).stdout.strip(), "2 calculados")
        c = json.loads((self.t / ".cache/irokai/colores.json").read_text())
        self.assertEqual((c[str(self.t / "roja.png")]["c"], c[str(self.t / "rota.png")]["c"]), ("rojo", ""))
        self.assertEqual(subprocess.run(orden, input=d, text=True, capture_output=True, env=self.env).stdout.strip(), "0 calculados")

    def test_el_saludo_habla_el_idioma_del_escritorio(self):
        subprocess.run(["magick", "-size", "64x36", "xc:#d02020", self.t / "a.png"], check=True); (self.t / "p.json").write_text("{}")
        stub = self.t / "bin"; stub.mkdir(); (stub / "fish").write_text("#!/bin/sh\n"); (stub / "fish").chmod(0o755)
        for idioma, si, no in (("en", "  desktop", "  escritorio"), ("es", "  escritorio", "  desktop")):
            r = subprocess.run([sys.executable, S / "bienvenida.py", self.t / "a.png", "色", "Nord", "a", self.t / "p.json", self.t],
                               env={**self.env, "IROKAI_IDIOMA": idioma, "PATH": f"{stub}:{os.environ['PATH']}"}, capture_output=True, text=True)
            self.assertEqual(r.returncode, 0, r.stderr); c = (self.t / "config.jsonc").read_text(); self.assertIn(si, c); self.assertNotIn(no, c)


class Atajos(Base):
    def test_no_se_restablece_sobre_una_tecla_ocupada(self):
        def a(*x): return subprocess.run([sys.executable, S / "atajos_usuario.py", R / "config/hypr/irokai-atajos.lua", self.t / "b.lua", self.t / "a.json", self.t / "s.lua", *x], capture_output=True, text=True)
        (self.t / "b.lua").write_text("")
        self.assertEqual(a("cambiar", "Super+Alt+K", "Super+Alt+J").returncode, 0); r = a("cambiar", "Super+Alt+D", "Super+Alt+K"); self.assertEqual(r.returncode, 0, r.stderr)
        self.assertNotEqual(a("restablecer", "Super+Alt+K").returncode, 0)
        self.assertEqual(a("restablecer", "Super+Alt+D").returncode, 0); self.assertEqual(a("restablecer", "Super+Alt+K").returncode, 0)


if __name__ == "__main__":
    unittest.main()
