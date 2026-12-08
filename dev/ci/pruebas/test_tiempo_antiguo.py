"""Tiempo: sin conexión desde hace más de 2 h, Hoy y el widget dicen de cuándo son los datos («de hace 5 h»)
en vez de hacerlos pasar por los de ahora."""
import unittest
from pathlib import Path

S = Path(__file__).resolve().parents[3] / "shell"


class TiempoAntiguo(unittest.TestCase):
    def test(self):
        t = (S / "servicios/Tiempo.qml").read_text(encoding="utf-8")
        self.assertIn('import "Hace.js" as Hace', t)
        self.assertIn("raiz.reloj - datos.hora < 7200000", t)
        self.assertIn('(Tiempo.antiguedad() ? " · " + Tiempo.antiguedad() : "")', (S / "modulos/hoy/Hoy.qml").read_text(encoding="utf-8"))
        self.assertEqual((S / "modulos/widgets/TiempoW.qml").read_text(encoding="utf-8").count("Tiempo.antiguedad() ?"), 2)


if __name__ == "__main__":
    unittest.main()
