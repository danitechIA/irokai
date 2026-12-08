"""07/12/2026: dev/probar-paneles.py (con probar-clics) pulsó «lock» en los rápidos «tarjetas» y bloqueó la pantalla
del escritorio real: la lista de lo peligroso no conocía los nombres de iconos Material. Las dos herramientas de clics no los pulsan."""
import re, unittest
from pathlib import Path

D = Path(__file__).resolve().parents[2]


def peligro(f):
    s = (D / f).read_text()
    m = re.search(r'PELIGRO = (re\.compile\(.*?, re\.I\))', s, re.S)
    return eval(m.group(1), {"re": re})


class NoBloquea(unittest.TestCase):
    def test(self):
        for f in ("probar-clics.py", "probar-menus.py"):
            p = peligro(f)
            for t in ("lock", "power_settings_new", "logout", "restart_alt", "Bloquear", "󰌾", "Apagar"):
                self.assertTrue(p.search(t), f"{f} pulsaría «{t}»")
            for t in ("volume_down", "settings", "dark_mode", "No molestar", "clock"):
                self.assertFalse(p.search(t), f"{f} no pulsaría «{t}»")


if __name__ == "__main__":
    unittest.main()
