"""Portapapeles: el texto llega en hexadecimal; un corte a mitad de un carácter UTF-8 no debe perder la copia."""
import json, shutil, subprocess, unittest
from pathlib import Path

AQUI = Path(__file__).resolve().parent


@unittest.skipUnless(shutil.which("node"), "sin node")
class Hex(unittest.TestCase):
    def test_decodifica(self):
        r = json.loads(subprocess.run(["node", str(AQUI / "portapapeles_hex.js")], capture_output=True, text=True, check=True).stdout)
        self.assertEqual(r["normal"], "hola ñandú 🎌\nlínea 2")
        self.assertEqual(r["cortado1"], "adiós ")
        self.assertEqual(r["cortado3"], "adiós ")
        self.assertEqual(r["impar"], "abc")
        self.assertEqual(r["vacio"], "")

    def test_el_servicio_lo_usa(self):
        qml = (AQUI.parents[2] / "shell/servicios/Portapapeles.qml").read_text(encoding="utf-8")
        self.assertIn("const t = Hex.texto(l)", qml)
        self.assertIn('import "Hex.js" as Hex', qml)


if __name__ == "__main__":
    unittest.main()
