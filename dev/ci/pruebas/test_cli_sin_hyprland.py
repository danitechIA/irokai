"""Órdenes del CLI sin Hyprland (desde una TTY, por SSH o con Hyprland caído), auditoría de robustez 05/12/2026: hz, pantallas,
restaurar y demo soltaban un error de Python (json sobre una respuesta vacía). Ahora dicen claro que no hay escritorio."""
import os, subprocess, tempfile, unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3]


class CliSinHyprland(unittest.TestCase):
    def test_mensaje_claro(self):
        with tempfile.TemporaryDirectory() as h:
            stub = Path(h) / "stub"; stub.mkdir()
            for c in ("hyprctl", "qs", "notify-send", "systemctl"):
                (stub / c).write_text("#!/bin/sh\nexit 1\n"); (stub / c).chmod(0o755)
            env = {"HOME": h, "IROKAI_PRUEBAS": "1", "PATH": f"{stub}:/usr/bin:/bin", "LANG": "C.UTF-8", "TERM": "dumb"}
            for orden in ("hz", "pantallas", "restaurar", "demo"):
                r = subprocess.run(["bash", str(R / "bin/irokai"), orden], env=env, capture_output=True, text=True, timeout=30, stdin=subprocess.DEVNULL)
                salida = r.stdout + r.stderr
                self.assertNotIn("Traceback", salida, orden)
                self.assertIn("Hyprland no responde", salida, orden)
                self.assertNotEqual(r.returncode, 0, orden)


if __name__ == "__main__":
    unittest.main()
