"""Vigilante del escritorio al cerrar la sesión (auditoría de robustez, 05/12/2026): al apagar, Hyprland se va y el shell muere
(código 255/ABRT). El vigilante lo apuntaba como caída («se ha reiniciado solo hoy» en el diagnóstico) y lo relanzaba en
plena salida. Ahora, si Hyprland ya no responde, sale sin apuntar nada."""
import os, shutil, subprocess, tempfile, unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3]


class VigilanteSesionCerrandose(unittest.TestCase):
    def setUp(self):
        self.t = tempfile.mkdtemp(prefix="irokai-vigilante-")
        self.stubs = os.path.join(self.t, "stub"); os.makedirs(self.stubs)
        self.home = os.path.join(self.t, "home"); os.makedirs(self.home)
        self.log = os.path.join(self.t, "qs.log")
        for c in ("pkill", "noctalia", "notify-send", "systemctl"):
            self.falso(c, "exit 0")
        self.falso("pgrep", "exit 1")                                  # no hay otro shell
        self.falso("qs", f'echo "$*" >> "{self.log}"; exit 255')       # muere como al cerrar la sesión
        self.falso("hyprctl", "exit 1")                                # Hyprland ya se ha ido

    def tearDown(self):
        shutil.rmtree(self.t, ignore_errors=True)

    def falso(self, nombre, cuerpo):
        p = os.path.join(self.stubs, nombre)
        open(p, "w").write(f"#!/bin/sh\n{cuerpo}\n"); os.chmod(p, 0o755)

    def test_no_es_una_caida(self):
        env = {"HOME": self.home, "PATH": f"{self.stubs}:/usr/bin:/bin", "LANG": "C.UTF-8", "TERM": "dumb", "XDG_RUNTIME_DIR": self.t,
               "IROKAI_PRUEBAS": "1", "IROKAI_HOME": str(R)}
        subprocess.run(["bash", str(R / "bin/irokai"), "_escritorio"], env=env, capture_output=True, timeout=30)
        self.assertEqual(open(self.log).read().count("-c irokai"), 1)          # no se relanza
        reg = os.path.join(self.home, ".local/state/irokai/escritorio.log")
        self.assertFalse(os.path.exists(reg) and "se cerró" in open(reg).read())


if __name__ == "__main__":
    unittest.main()
