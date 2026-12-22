"""En un portátil pequeño los widgets de un escritorio no se pisan: se encogen lo justo (Zonas.encaje). A 1920×1080 o más no
cambia nada, y lo que ya se pisaba allí a propósito no cuenta."""
import json, shutil, subprocess, unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3]
JS = r"""
const vm = require("vm"), fs = require("fs"); const c = {}
vm.runInNewContext(fs.readFileSync(process.argv[1], "utf8").replace(".pragma library", "") + ";this.encaje = encaje", c)
const m = { izq: 12, der: 12, arriba: 50, abajo: 12 }, dos = [{ x: 0.5, y: 0.3, w: 500, h: 260 }, { x: 0.5, y: 0.6, w: 500, h: 260 }]
const juntos = [{ x: 0.5, y: 0.5, w: 400, h: 200 }, { x: 0.5, y: 0.52, w: 300, h: 100 }]
const pie = [{ x: 0.5, y: 0.85, w: 600, h: 90 }]
console.log(JSON.stringify({ grande: c.encaje(dos, 1920, 1080, m, null), enorme: c.encaje(dos, 3840, 2160, m, null), portatil: c.encaje(dos, 1366, 768, m, null),
    aposta: c.encaje(juntos, 1366, 768, m, null), sinDock: c.encaje(pie, 1280, 720, m, null), dock: c.encaje(pie, 1280, 720, m, { largo: 400, grueso: 80 }), nada: c.encaje([], 1366, 768, m, null) }))
"""


class PantallaPequena(unittest.TestCase):
    def test_encaje(self):
        if not shutil.which("node"): self.skipTest("sin node")
        r = json.loads(subprocess.run(["node", "-e", JS, str(R / "shell/modulos/widgets/Zonas.js")], capture_output=True, text=True, check=True).stdout)
        for k in ("grande", "enorme", "aposta", "sinDock", "nada"): self.assertEqual(r[k], 1, k)
        self.assertTrue(0.6 <= r["portatil"] < 1, r)
        self.assertTrue(0.6 <= r["dock"] < 1, r)

    def test_lo_guardado_no_cambia(self):
        w = (R / "shell/modulos/widgets/Widgets.qml").read_text()
        self.assertIn('Widgets_.cambiar(w.modelData.i, "escala", w.escalaViva)', w)
        self.assertIn("if (ventana.editando) return", w)


if __name__ == "__main__": unittest.main()
