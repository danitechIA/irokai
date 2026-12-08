"""Lanzador · portapapeles: «hace 5 min · 3 líneas», fechas sin «hace», y orden estable (antes salía revuelto)."""
import json, shutil, subprocess, unittest
from pathlib import Path

AQUI = Path(__file__).resolve().parent
RAIZ = AQUI.parents[2]


@unittest.skipUnless(shutil.which("node"), "sin node")
class Clip(unittest.TestCase):
    def test_textos(self):
        r = json.loads(subprocess.run(["node", str(AQUI / "lanzador_clip.js")], capture_output=True, text=True, check=True).stdout)
        self.assertEqual((r["ahora"], r["min"], r["h"], r["ayer"], r["fecha"]), ("ahora", "5 min", "2 h", "ayer 08:05", "29 nov"))
        self.assertEqual(r["sub1"], "hace 5 min · 3 líneas")
        self.assertEqual(r["sub2"], "󰐃 Fijado · 29 nov")
        self.assertEqual(r["sub3"], "ahora mismo · imagen")
        self.assertEqual(r["sub4"], "")


class Usos(unittest.TestCase):
    def test_orden_estable_y_compartido(self):
        lanz = (RAIZ / "shell/modulos/lanzador/Lanzador.qml").read_text(encoding="utf-8")
        self.assertIn("return r.sort((a, b) => b.p - a.p || a.n - b.n)", lanz)
        self.assertIn("sub: Clip.sub(e)", lanz)
        aviso = (RAIZ / "shell/modulos/notificaciones/Aviso.qml").read_text(encoding="utf-8")
        self.assertIn("function haceCuanto(h) { return Hace.hace(h) }", aviso)


if __name__ == "__main__":
    unittest.main()
