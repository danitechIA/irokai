"""Medidor de la GPU Intel: solo mientras algo enseña el sistema (antes, servicio de systemd todo el día: ~1 % de un núcleo
y la GPU despertada cada segundo). Muere con el escritorio y su intel_gpu_top con él; los equipos instalados lo apagan."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from fuente_cli import cli, cli_shell  # noqa: E402
import unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3]


class GpuBajoDemanda(unittest.TestCase):
    def test(self):
        s = (R / "shell/servicios/Sistema.qml").read_text(encoding="utf-8")
        self.assertIn("running: raiz.usuarios > 0 && raiz._intelTop", s)
        self.assertIn('["setpriv", "--pdeathsig", "TERM", "python3", Irokai.share + "/gpu_intel.py"]', s)
        self.assertIn('ORDEN = ["setpriv", "--pdeathsig", "TERM"] + ORDEN', (R / "share/gpu_intel.py").read_text(encoding="utf-8"))
        self.assertNotIn("enable --now irokai-gpu.service", (R / "install.sh").read_text(encoding="utf-8"))
        b = cli()
        self.assertIn("gpu_servicio_fuera() {", b)
        self.assertGreaterEqual(b.count("gpu_servicio_fuera"), 3)          # definición + post_actualizar + al iniciar sesión


if __name__ == "__main__":
    unittest.main()
