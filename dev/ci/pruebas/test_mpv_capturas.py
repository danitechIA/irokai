"""Al actualizar, las capturas de mpv pasan a la carpeta de imágenes del sistema; una configuración tocada por la persona no cambia."""
import re, subprocess, tempfile, unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3]
SH = (R / "lib/irokai/91-updates.sh").read_text(encoding="utf-8")
FUNCION = re.search(r"^mpv_capturas\(\) \{.*?^\}", SH, re.S | re.M).group(0)
NUESTRA = "screenshot-directory=~/Imágenes/Capturas"


class Mpv(unittest.TestCase):
    def pasar(self, texto, carpeta):
        with tempfile.TemporaryDirectory() as h:
            f = Path(h, ".config/mpv/mpv.conf"); f.parent.mkdir(parents=True)
            if texto is not None: f.write_text(texto, encoding="utf-8")
            guion = f'set -u; HOME="{h}"; CFG="$HOME/.config"; xdg-user-dir() {{ echo "{carpeta}"; }}\n{FUNCION}\nmpv_capturas'
            r = subprocess.run(["bash", "-c", guion.replace("@", h)], capture_output=True, text=True, timeout=20)
            self.assertEqual((r.returncode, r.stderr), (0, ""))
            return f.read_text(encoding="utf-8").replace(h, "@") if f.exists() else None

    def test_en_ingles(self):
        self.assertEqual(self.pasar(f"osc=yes\n{NUESTRA}\nkeep-open=yes\n", r"@/My & Pics\\1"), "osc=yes\nscreenshot-directory=@/My & Pics\\1/Capturas\nkeep-open=yes\n")

    def test_no_toca(self):
        for texto, carpeta in ((NUESTRA + "\n", "@/Imágenes"), (NUESTRA + "\n", "@"), (NUESTRA + "\n", ""),
                               ("screenshot-directory=~/fotos\n", "@/Pictures"), ("# " + NUESTRA + "\n", "@/Pictures"), (None, "@/Pictures")):
            self.assertEqual(self.pasar(texto, carpeta), texto)

    def test_nuestra_linea_y_llamada(self):
        self.assertIn(NUESTRA, (R / "config/mpv/mpv.conf").read_text(encoding="utf-8"))
        self.assertRegex(SH.split("post_actualizar()")[1], r"\n    mpv_capturas ")


if __name__ == "__main__": unittest.main()
