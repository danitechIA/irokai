"""Bluetooth: aviso de poca batería (15 % y 5 %), una vez por umbral, que se rearma al cargar o desconectar."""
import json, shutil, subprocess, unittest
from pathlib import Path

AQUI = Path(__file__).resolve().parent


@unittest.skipUnless(shutil.which("node"), "sin node")
class BateriaBT(unittest.TestCase):
    def test_umbral(self):
        r = json.loads(subprocess.run(["node", str(AQUI / "bateria_bt.js")], capture_output=True, text=True, check=True).stdout)
        self.assertEqual(r["pasos"], [[], [14], [], [5], [], [], [15]])
        self.assertEqual(r["sinBateria"], 0)
        self.assertEqual(r["desconectadoOlvida"], 0)

    def test_servicio(self):
        b = (AQUI.parents[2] / "shell/servicios/Bluetooth.qml").read_text(encoding="utf-8")
        self.assertIn('import "BateriaBT.js" as BB', b)
        self.assertIn("const r = BB.revisar(ds, avisados)", b)


if __name__ == "__main__":
    unittest.main()
