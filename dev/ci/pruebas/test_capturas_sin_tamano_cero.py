"""Vista general y cambiador con muchas ventanas (auditoría de robustez, 05/12/2026): una ventana de 0×0 (recién creada o
escondida) recibía su captura, se pedía un búfer vacío y, sin dmabuf, el error de protocolo de Wayland tumbaba el
escritorio entero. Ahora solo se captura una ventana de al menos 16×16."""
import unittest
from pathlib import Path

S = Path(__file__).resolve().parents[3] / "shell/modulos"


class CapturasSinTamanoCero(unittest.TestCase):
    def test_vista(self):
        self.assertIn("win.o.size[0] >= 16 && win.o.size[1] >= 16 ? win.modelData.wayland : null", (S / "vista/Vista.qml").read_text(encoding="utf-8"))

    def test_cambiador(self):
        c = (S / "cambiador/CambiadorApps.qml").read_text(encoding="utf-8")
        self.assertIn("function conTamano(v)", c)
        self.assertIn("panel.conTamano(app.modelData.ventana) ? app.modelData.ventana.wayland : null", c)


if __name__ == "__main__":
    unittest.main()
