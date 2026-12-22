"""Los colores de las apps del sistema (GTK, Qt, KDE, btop, cava) ya no dependen de tener Noctalia: antes, en cualquier distro sin
él, esas apps no cambiaban nunca de color (22/12/2026). Lo que el usuario tenga en cada archivo se queda como estaba."""
import configparser, json, os, re, subprocess, sys, tempfile, unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(R / "share"))
import colores_sistema as cs
from paleta_formato import normalizar


class ColoresSistema(unittest.TestCase):
    def setUp(self):
        t = tempfile.TemporaryDirectory(); self.addCleanup(t.cleanup); self.h = Path(t.name); self.c = self.h / ".config"

    def orden(self, *a):
        env = {"HOME": str(self.h), "PATH": "/usr/bin:/bin", "IROKAI_PRUEBAS": "1", "LANG": "C.UTF-8"}
        return subprocess.run([sys.executable, str(R / "share/colores_sistema.py"), *map(str, a)], env=env, capture_output=True, text=True)

    def pon(self, ruta, texto):
        f = self.c / ruta; f.parent.mkdir(parents=True, exist_ok=True); f.write_text(texto); return f

    def test_todas_las_paletas_de_serie(self):
        for p in sorted((R / "share/temas").glob("*.json")):
            r = self.orden("aplicar", p, "dark"); self.assertEqual(r.returncode, 0, f"{p.name}: {r.stderr}")
            for v in "34":
                css = (self.c / f"gtk-{v}.0/irokai.css").read_text()
                self.assertFalse([l for l in css.splitlines()[1:] if not re.fullmatch(r"@define-color [a-z_]+ #[0-9a-f]{6};", l, re.I)], p.name)
            k = configparser.ConfigParser(interpolation=None, strict=True); k.optionxform = str
            k.read_string((self.h / ".local/share/color-schemes/irokai.colors").read_text())
            self.assertIn("Colors:Header][Inactive", k.sections()); self.assertRegex(k["Colors:Window"]["BackgroundNormal"], r"^\d+,\d+,\d+$")

    def test_lo_seleccionado_se_lee(self):
        for p in sorted((R / "share/temas").glob("*.json")):
            c = normalizar(json.load(open(p)), "dark"); c["bien"] = c["aviso"] = c["primary"]; g = cs.kde(c)
            a = lambda t: "#" + "".join(f"{int(x):02x}" for x in t.split(","))
            for de in ("Colors:Selection", "Colors:Window"):      # Dolphin pinta el panel lateral con el texto de la ventana
                self.assertGreaterEqual(cs.contraste(a(g[de]["ForegroundNormal"]), a(g["Colors:Selection"]["BackgroundNormal"])), 4.45, f"{p.name} {de}")

    def test_qt_son_22_papeles(self):
        c = normalizar(json.load(open(R / "share/temas/nord.json")), "dark")
        for l in cs.qt(c).splitlines()[1:]: self.assertEqual(len(l.split("=")[1].split(", ")), 22, l)

    def test_respeta_lo_del_usuario_y_se_quita(self):
        g = self.pon("gtk-3.0/gtk.css", '@import url("noctalia.css");\n@import \'colors.css\';\nbutton { color: red; }\n')
        q = self.pon("qt6ct/qt6ct.conf", "[Appearance]\ncolor_scheme_path=/x/noctalia.conf\nicon_theme=Papirus\n\n[Fonts]\nfixed=a\n")
        k = self.pon("kdeglobals", "[Colors:Window]\nBackgroundNormal=1,2,3\n\n[General]\nTerminalApplication=kitty\nColorScheme=Otro\n\n[Icons]\nTheme=Papirus\n")
        b = self.pon("btop/btop.conf", 'color_theme = "Default"\nvim_keys = True\n')
        v = self.pon("cava/config", "# mío\n[general]\nframerate = 60\n[color]\nbackground = default\n[smoothing]\nnoise_reduction = 7\n")
        pal = R / "share/temas/nord.json"
        self.assertEqual(self.orden("aplicar", pal, "dark").returncode, 0)
        self.assertEqual(g.read_text(), '@import url("irokai.css");\n@import \'colors.css\';\nbutton { color: red; }\n')
        self.assertIn("icon_theme=Papirus\n", q.read_text()); self.assertNotIn("noctalia", q.read_text()); self.assertIn("custom_palette=true", q.read_text().split("[Fonts]")[0])
        t = k.read_text(); self.assertEqual(t.count("[Colors:Window]"), 1); self.assertNotIn("1,2,3", t); self.assertIn("TerminalApplication=kitty", t); self.assertIn("ColorScheme=irokai", t); self.assertIn("Theme=Papirus", t)
        self.assertIn('color_theme = "irokai"\nvim_keys = True', b.read_text())
        self.assertIn('[color]\nbackground = default\ntheme="irokai"\n[smoothing]', v.read_text()); self.assertIn("# mío", v.read_text())
        antes = {f: (f.read_text(), f.stat().st_mtime_ns) for f in (g, q, k, b, v)}
        self.orden("aplicar", pal, "dark")
        self.assertEqual(antes, {f: (f.read_text(), f.stat().st_mtime_ns) for f in antes}, "sin cambios no se reescribe nada")
        self.assertEqual(self.orden("quitar").returncode, 0)
        self.assertEqual(g.read_text(), "@import 'colors.css';\nbutton { color: red; }\n")
        for f in (q, k, b, v): self.assertNotIn("irokai", f.read_text().lower(), f.name)
        self.assertEqual([p for p in self.h.rglob("*irokai*")], [])

    def test_paleta_incompleta_no_toca_nada(self):
        p = self.h / "p.json"; p.write_text('{"primary": "#112233"}')
        self.assertEqual(self.orden("aplicar", p, "dark").returncode, 1); self.assertFalse(self.c.exists())

    def test_enlace_se_conserva(self):
        real = self.h / "dotfiles.css"; real.write_text("a {}\n"); (self.c / "gtk-4.0").mkdir(parents=True); (self.c / "gtk-4.0/gtk.css").symlink_to(real)
        self.orden("aplicar", R / "share/temas/nord.json", "light")
        self.assertTrue((self.c / "gtk-4.0/gtk.css").is_symlink()); self.assertIn("irokai.css", real.read_text())

    def test_la_cli_no_necesita_noctalia(self):
        s = (R / "lib/irokai/30-hyprland.sh").read_text(); f = s[s.index("plantillas_sistema() {"):s.index("colores_rapidos() {")]
        self.assertNotIn("noctalia", f.lower())


if __name__ == "__main__": unittest.main()
