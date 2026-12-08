"""Auditoría 07/12/2026: las filas del aviso de volumen (forma, dónde sale, tiempo) solo se ven al salir el aviso; para
probarlas sin tocar el volumen de verdad, «qs ipc call osd probar» lo saca con un valor de ejemplo. El IpcHandler va en
un servicio único (Pantalla): en Osd.qml hay una copia por pantalla y la orden la cogía una sola, a veces sin foco."""
import unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3]


class OsdProbar(unittest.TestCase):
    def test(self):
        p = (R / "shell/servicios/Pantalla.qml").read_text()
        self.assertIn('IpcHandler { target: "osd"; function probar(): void { raiz.osdPrueba() } }', p)
        o = (R / "shell/modulos/osd/Osd.qml").read_text()
        self.assertNotIn("IpcHandler {", o)
        self.assertIn('function onOsdPrueba() { ventana.listo = true; ventana.ver("󰕾", 0.5) }', o)   # por ver(): respeta «Mostrar…»


if __name__ == "__main__":
    unittest.main()
