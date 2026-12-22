"""Tiempo sin red con una ciudad puesta (auditoría de robustez, 05/12/2026): decía «No encuentro «Barcelona»» en vez de
«Sin conexión». Desde el 08/12/2026 la ciudad se busca sin internet (share/tiempo.py): sin red sale con 7 y una
ciudad que no existe con 3, aunque no haya red."""
import os, shutil, subprocess, sys, unittest
from pathlib import Path
import sys
sys.path.insert(0, str(Path(__file__).resolve().parent))
from fuente_qml import leer as leer_qml  # noqa: E402

R = Path(__file__).resolve().parents[3]
T = leer_qml(R / "shell/servicios/Tiempo.qml")
RED = shutil.which("unshare") and subprocess.run(["unshare", "-rn", "true"]).returncode == 0


def correr(ciudad):
    return subprocess.run(["unshare", "-rn", "env", f"CIUDAD={ciudad}", sys.executable, "-I", str(R / "share/tiempo.py")], capture_output=True, timeout=60)


class TiempoSinRed(unittest.TestCase):
    def test_codigo(self):
        self.assertIn('codigo === 3 ? (Ajustes.a.ciudad ? "No encuentro «"', T)
        self.assertIn(': "Sin conexión"', T)

    @unittest.skipUnless(RED, "sin unshare")
    def test_de_verdad_sin_red(self):
        self.assertEqual(correr("Barcelona").returncode, 7)

    @unittest.skipUnless(RED, "sin unshare")
    def test_ciudad_inventada_sin_red(self):
        self.assertEqual(correr("Xyzzyqwe").returncode, 3)


if __name__ == "__main__":
    unittest.main()
