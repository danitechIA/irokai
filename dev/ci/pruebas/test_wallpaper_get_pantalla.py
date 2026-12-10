"""«wallpaper_get <pantalla>» (bin/irokai) tiene que dar el fondo de ESA pantalla (prueba-total 08/12/2026:
el puente de Irokai 3 pasaba siempre "" y devolvía el de la pantalla principal)."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from fuente_cli import cli, cli_shell  # noqa: E402
import re, unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3]


class WallpaperGet(unittest.TestCase):
    def test_pasa_la_pantalla(self):
        b = cli()
        linea = re.search(r"^wallpaper_get\(\)(.*)$", b, re.M).group(1)
        self.assertIn('qs_ipc fondo actual "${1:-}"', linea)
        q = (R / "shell/servicios/Fondo.qml").read_text(encoding="utf-8")
        self.assertIn("function actual(pantalla: string): string { return pantalla ? raiz.de(pantalla) : raiz.actual }", q)


if __name__ == "__main__":
    unittest.main()
