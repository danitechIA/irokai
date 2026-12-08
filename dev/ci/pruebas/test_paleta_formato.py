"""Paletas de Noctalia (mPrimary, terminal.normal.black…) → claves M3 de las plantillas. Regresión del 01/12/2026:
con «colores fijos» la terminal, los bordes y Discord salían todos #ff00ff."""
import json, subprocess, sys, tempfile, unittest
from pathlib import Path

RAIZ = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(RAIZ / "share"))
import paleta_formato as F  # noqa: E402

NOCT = {"mPrimary": "#e4bf67", "mOnPrimary": "#221d11", "mSecondary": "#a88de2", "mOnSecondary": "#161122", "mTertiary": "#87d864",
        "mOnTertiary": "#162211", "mError": "#fd4663", "mOnError": "#252118", "mSurface": "#292314", "mOnSurface": "#f3f3f2",
        "mSurfaceVariant": "#372e1b", "mOnSurfaceVariant": "#b6b4af", "mOutline": "#524f47", "mShadow": "#000000",
        "terminal": {"foreground": "#f3f3f2", "background": "#292314", "selectionFg": "#b6b4af", "selectionBg": "#372e1b",
                     "cursorText": "#292314", "cursor": "#f3f3f2",
                     "normal": {c: "#111111" for c in ("black", "red", "green", "yellow", "blue", "magenta", "cyan", "white")},
                     "bright": {c: "#eeeeee" for c in ("black", "red", "green", "yellow", "blue", "magenta", "cyan", "white")}}}


class PaletaFormato(unittest.TestCase):
    def test_noctalia_a_m3(self):
        p = F.normalizar(NOCT)
        self.assertEqual(p["primary"], "#e4bf67")
        self.assertEqual(p["terminal_background"], "#292314")
        self.assertEqual(p["terminal_bright_white"], "#eeeeee")
        self.assertEqual(p["terminal_cursor_text"], "#292314")

    def test_m3_se_queda_igual_y_lado(self):
        self.assertEqual(F.normalizar({"dark": {"primary": "#123456"}, "light": {"primary": "#654321"}}, "light"), {"primary": "#654321"})

    def test_plantillas_de_irokai_completas_con_paleta_de_noctalia(self):
        p = F.normalizar(NOCT)
        for t in ("kitty.conf", "hyprland.lua"):
            self.assertEqual(F.falta((RAIZ / "share/plantillas" / t).read_text(), p), [], t)

    def test_rapido_no_escribe_temas_rotos(self):
        with tempfile.TemporaryDirectory() as d:
            pal, plant, sal = Path(d, "p.json"), Path(d, "t.conf"), Path(d, "s.conf")
            pal.write_text(json.dumps(NOCT)); sal.write_text("viejo")
            plant.write_text("background {{colors.terminal_background.default.hex}}\nx {{colors.no_existe.default.hex}}\n")
            subprocess.run([sys.executable, str(RAIZ / "share/rapido.py"), str(pal), "dark", f"{plant}:{sal}"], check=True, capture_output=True)
            self.assertEqual(sal.read_text(), "viejo")
            plant.write_text("background {{colors.terminal_background.default.hex}}\n")
            subprocess.run([sys.executable, str(RAIZ / "share/rapido.py"), str(pal), "dark", f"{plant}:{sal}"], check=True)
            self.assertEqual(sal.read_text(), "background #292314\n")


if __name__ == "__main__":
    unittest.main()
