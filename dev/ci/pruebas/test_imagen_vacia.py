"""El widget Imagen sin imagen explicaba dónde estaba el ajuste; ahora lleva a él con un botón (22/12/2026)."""
import unittest
from pathlib import Path

W = Path(__file__).resolve().parents[3] / "shell/modulos/widgets/ImagenW.qml"


class ImagenVacia(unittest.TestCase):
    def test_boton_a_su_apartado(self):
        t = W.read_text(encoding="utf-8")
        self.assertIn('Paneles.abrir("centro", n >= 0 ? "widgets:" + n : "widgets")', t)
        self.assertNotIn("Centro → Widgets", t)

    def test_el_centro_baja_hasta_el(self):
        """«Más en el Centro» abría la pestaña por arriba: el apartado desplegado quedaba fuera de la vista."""
        t = (W.parents[1] / "centro/CentroPanel.qml").read_text(encoding="utf-8")
        self.assertIn("bajando = mw ? 25 : 0", t)
        self.assertIn("if (it.modelData === panel.abrirPuesto) { lista.contentY =", t)


if __name__ == "__main__":
    unittest.main()
