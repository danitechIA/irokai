"""Teclado del sistema (22/12/2026, Debian en una máquina virtual): localectl responde «(unset)» y Hyprland salía con una barra
de error («Invalid keyboard layout: (unset),us»). También: la bienvenida cabe en pantallas pequeñas."""
import os, subprocess, tempfile, unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3]


class Teclado(unittest.TestCase):
    def lee(self, respuesta, archivo=""):
        with tempfile.TemporaryDirectory() as d:
            x = Path(d) / "localectl"; x.write_text(f"#!/bin/sh\necho 'System Locale: LANG=C'\necho '    X11 Layout: {respuesta}'\n"); x.chmod(0o755)
            k = Path(d) / "keyboard"; k.write_text(archivo)
            return subprocess.run(["bash", "-c", f'source "{R}/share/distro.sh"; distro_teclado'], capture_output=True, text=True,
                                  env={"PATH": f"{d}:{os.environ['PATH']}", "HOME": d, "IROKAI_TECLADO": str(k)}).stdout.strip()

    def test_lo_que_dice_el_sistema(self):
        self.assertEqual(self.lee("es"), "es")
        self.assertEqual(self.lee("latam,us"), "latam,us")

    def test_sin_configurar(self):
        self.assertEqual(self.lee("(unset)"), "")
        self.assertEqual(self.lee("(unset)", 'XKBMODEL="pc105"\nXKBLAYOUT="es"\nXKBVARIANT=""\n'), "es")
        self.assertEqual(self.lee("n/a", 'XKBLAYOUT=""\n'), "")

    def test_arregla_los_ya_instalados(self):
        s = (R / "lib/irokai/91-updates.sh").read_text(); i = s.index("    grep -qs 'kb_layout = \"(unset)"); trozo = s[i:s.index("# Per-version migrations")]
        with tempfile.TemporaryDirectory() as d:
            f = Path(d) / "hypr/config/inputs.lua"; f.parent.mkdir(parents=True); f.write_text('input = {\n kb_layout = "(unset),us",\n}\n')
            k = Path(d) / "keyboard"; k.write_text('XKBLAYOUT="es"\n'); x = Path(d) / "localectl"; x.write_text("#!/bin/sh\n"); x.chmod(0o755)
            subprocess.run(["bash", "-c", "f() {\n" + trozo + "\n}; f"], env={"PATH": f"{d}:{os.environ['PATH']}", "HOME": d, "CFG": d, "SHARE": str(R / "share"), "IROKAI_TECLADO": str(k)}, check=True)
            self.assertIn('kb_layout = "es,us"', f.read_text())

    def test_el_instalador_lo_usa(self):
        self.assertIn('DISTRIB="$(distro_teclado)"', (R / "install.sh").read_text())


class BienvenidaCabe(unittest.TestCase):
    def test_se_desplaza_y_el_texto_baja_de_linea(self):
        t = (R / "shell/modulos/centro/Bienvenida.qml").read_text()
        self.assertIn("contentHeight: pasos.implicitHeight", t)
        self.assertRegex(t, r"raiz\.textos\[raiz\.paso\][^\n]*WordWrap")


class AvisoGuiutils(unittest.TestCase):
    """Debian no trae hyprland-guiutils: Hyprland ponía un aviso amarillo sobre la barra en cada inicio de sesión."""
    def test_sin_aviso(self):
        import pathlib
        f = (pathlib.Path(__file__).resolve().parents[3] / "config/hypr/irokai.lua").read_text(encoding="utf-8")
        self.assertIn("disable_hyprland_guiutils_check = true", f)


if __name__ == "__main__":
    unittest.main()
