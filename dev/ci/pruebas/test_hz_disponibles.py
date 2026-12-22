"""Centro → Frecuencia de la pantalla: solo las que tiene la pantalla. Antes ofrecía 7 fijas y en una de 60/144 Hz las
flechas iban a 120 o 165 y no pasaba nada (04/12/2026, clic real)."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from fuente_cli import cli, cli_shell  # noqa: E402
import subprocess, unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3]
SRC = cli()
F = (R / "shell/modulos/centro/Filas.js").read_text(encoding="utf-8")
MON = '[{"name":"eDP-1","width":1920,"height":1080,"availableModes":["1920x1080@144.00Hz","1920x1080@60.00Hz","1280x720@120.00Hz"]}]'


class HzDisponibles(unittest.TestCase):
    def test_solo_las_de_su_resolucion(self):
        r = subprocess.run([sys.executable, str(R / "share/compositor_datos.py")], input=MON, capture_output=True, text=True)
        self.assertEqual(r.stdout.splitlines()[0], "60,144")

    def test_centro_las_usa(self):
        self.assertIn('printf \'"hzs":"%s",\' "${H[0]:-}"', SRC)
        self.assertIn('String(d.hzs || "").split(",")', F)
        self.assertNotIn('opciones: ["Máxima", "60 Hz", "75 Hz"', F)


if __name__ == "__main__":
    unittest.main()
