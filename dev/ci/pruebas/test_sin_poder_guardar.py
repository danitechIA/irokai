"""Carpeta sin permiso o disco lleno (auditoría de robustez, 05/12/2026): las órdenes soltaban «Permiso denegado»,
PermissionError o «File too large» y «canal beta» decía «✔» sin haber guardado. Ahora no se hace nada y se dice claro;
lo de solo mirar (estado, diagnóstico…) sigue."""
import os, subprocess, tempfile, unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3]


def correr(h, *orden, extra_path=""):
    env = {"HOME": h, "IROKAI_PRUEBAS": "1", "PATH": f"{extra_path}{h}/stub:/usr/bin:/bin", "LANG": "C.UTF-8", "TERM": "dumb"}
    r = subprocess.run(["bash", str(R / "bin/irokai"), *orden], env=env, capture_output=True, text=True, timeout=60, stdin=subprocess.DEVNULL)
    return r.returncode, r.stdout + r.stderr


class SinPoderGuardar(unittest.TestCase):
    def setUp(self):
        self.t = tempfile.TemporaryDirectory(); h = self.h = self.t.name
        for d in ("stub", ".local/state/irokai", ".config/irokai", ".cache/irokai"): os.makedirs(f"{h}/{d}")
        for c in ("qs", "hyprctl", "notify-send", "systemctl"):
            Path(f"{h}/stub/{c}").write_text("#!/bin/sh\nexit 0\n"); os.chmod(f"{h}/stub/{c}", 0o755)

    def tearDown(self):
        os.chmod(f"{self.h}/.local/state/irokai", 0o700); self.t.cleanup()

    @unittest.skipIf(os.geteuid() == 0, "como root (contenedor de la CI) los permisos no impiden escribir")
    def test_sin_permiso(self):
        os.chmod(f"{self.h}/.local/state/irokai", 0o500)
        rc, out = correr(self.h, "canal", "beta")
        self.assertNotEqual(rc, 0); self.assertIn("no puede guardar", out); self.assertNotIn("✔", out); self.assertNotIn("Error", out)
        conf = Path(f"{self.h}/.config/irokai/irokai.conf")
        self.assertNotIn('beta', conf.read_text() if conf.exists() else "")
        rc, out = correr(self.h, "estado")
        self.assertNotIn("no puede guardar", out)

    def test_disco_lleno(self):
        Path(f"{self.h}/stub/df").write_text("#!/bin/sh\necho 'S 1K-blocks Used Available Capacity Mounted'\necho '/dev/x 1000 999 12 99% /'\n")
        os.chmod(f"{self.h}/stub/df", 0o755)
        rc, out = correr(self.h, "canal", "beta")
        self.assertNotEqual(rc, 0); self.assertIn("disco está lleno", out)


if __name__ == "__main__":
    unittest.main()
