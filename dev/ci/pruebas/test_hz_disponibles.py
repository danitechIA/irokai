"""Centro → Frecuencia de la pantalla: solo las que tiene la pantalla. Antes ofrecía 7 fijas y en una de 60/144 Hz las
flechas iban a 120 o 165 y no pasaba nada (04/12/2026, clic real)."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from fuente_cli import cli, cli_shell  # noqa: E402
import os, re, subprocess, tempfile, unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3]
SRC = cli()
F = (R / "shell/modulos/centro/Filas.js").read_text(encoding="utf-8")
MON = '[{"name":"eDP-1","width":1920,"height":1080,"availableModes":["1920x1080@144.00Hz","1920x1080@60.00Hz","1280x720@120.00Hz"]}]'


class HzDisponibles(unittest.TestCase):
    def test_solo_las_de_su_resolucion(self):
        f = re.search(r"(?ms)^hz_disponibles\(\) \{.*?^\}", SRC).group(0)
        with tempfile.TemporaryDirectory() as t:
            open(os.path.join(t, "hyprctl"), "w").write(f"#!/bin/sh\necho '{MON}'\n"); os.chmod(os.path.join(t, "hyprctl"), 0o755)
            r = subprocess.run(["bash", "-c", f + "\nhz_disponibles"], capture_output=True, text=True, env=dict(os.environ, PATH=t + ":" + os.environ["PATH"]))
        self.assertEqual(r.stdout.strip(), "60,144")

    def test_centro_las_usa(self):
        self.assertIn('printf \'"hzs":"%s",\' "$(hz_disponibles)"', SRC)
        self.assertIn('String(d.hzs || "").split(",")', F)
        self.assertNotIn('opciones: ["Máxima", "60 Hz", "75 Hz"', F)


if __name__ == "__main__":
    unittest.main()
