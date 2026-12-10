"""Irokai 3 doesn't carry Irokai 2 (Noctalia) pieces it no longer uses: the plugin, the orb builder, the Noctalia
settings editors, and a Hyprland hook that read Noctalia's settings.toml on every window event."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from fuente_cli import cli, cli_shell  # noqa: E402
import pathlib, re, unittest

R = pathlib.Path(__file__).resolve().parents[3]


class SinRestos2x(unittest.TestCase):
    def test_archivos_fuera(self):
        for f in ("share/noctalia-plugins", "share/esfera_instalar.sh", "share/apariencia.py", "share/visualizadores.py",
                  "share/widgets_iniciales.py", "share/ganchos.py", "share/inactividad.py", "share/dock.py", "share/tarjetas.py"):
            self.assertFalse((R / f).exists(), f)

    def test_cli_sin_funciones_de_noctalia(self):
        b = cli()
        for f in ("cmd_visualizador", "visualizador_py", "widgets_iniciales", "noct_poner", "esfera_por_defecto", "cmd_tiempo_noctalia"):
            self.assertIsNone(re.search(rf"\b{f}\b", b), f)
        for f in ("install.sh", "publicar.sh"):   # publicar.sh only exists in the private repo
            if not (R / f).exists(): continue
            t = (R / f).read_text(encoding="utf-8")
            self.assertNotIn("esfera_instalar", t); self.assertNotIn("noctalia-plugins", t)

    def test_hyprland_no_lee_noctalia_en_cada_ventana(self):
        lua = (R / "config/hypr/irokai.lua").read_text(encoding="utf-8")
        self.assertNotIn("settings.toml", lua)
        self.assertNotIn("ncs-visualizer", lua)
        cuerpo = re.search(r"(?ms)^function IROKAI_REVISAR_WIDGETS\(\).*?^end", lua).group(0)
        self.assertIn("animado_revisar", cuerpo); self.assertNotIn("noctalia", cuerpo)
        # without a video wallpaper the window list isn't walked at all
        self.assertRegex(lua, r'io\.open\(dir \.\. "animado"\)[^\n]*\n\s*if not v then')


if __name__ == "__main__":
    unittest.main()
