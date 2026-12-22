"""Sonido: Quickshell pierde el volumen de algunas apps que empiezan a sonar con el escritorio en marcha (0 % y barra muerta):
se suelta el nodo y se vuelve a seguir. Y cada salida lleva su icono (22/12/2026)."""
import json, shutil, subprocess, unittest
from pathlib import Path

S = Path(__file__).resolve().parents[3] / "shell/servicios"


class Volumen(unittest.TestCase):
    @unittest.skipIf(shutil.which("node") is None, "sin node")
    def test_funciones(self):
        js = (S / "Sonido.js").read_text(encoding="utf-8").replace(".pragma library", "") + """
        const n = (id, v) => ({ id, audio: { volumes: v } })
        console.log(JSON.stringify([sinVolumen([n(1, [1, 1]), n(2, []), { id: 3 }, null, n(4, [0])]),
            ["WH-1000XM5", "Auriculares USB", "Navi 31 HDMI/DP Audio", "Altavoces", "Starship Digital Stereo"].map(d => iconoSalida({ description: d })), iconoSalida(null)]))"""
        r = json.loads(subprocess.run(["node", "-e", js], capture_output=True, text=True, check=True).stdout)
        self.assertEqual(r[0], [2])                      # en 0 de verdad no es «sin volumen»
        self.assertEqual(r[1], ["󰋋", "󰋋", "󰍹", "󰓃", "󰓃"]); self.assertEqual(r[2], "󰓃")

    def test_se_vuelve_a_seguir(self):
        q = (S / "Sonido.qml").read_text(encoding="utf-8")
        self.assertIn("raiz.corrientes.filter(n => raiz.sueltos.indexOf(n.id) < 0)", q)
        self.assertIn("raiz.repasos >= 5", q)            # nunca sin fin


if __name__ == "__main__":
    unittest.main()
