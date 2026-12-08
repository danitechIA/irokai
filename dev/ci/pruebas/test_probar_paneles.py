"""dev/probar-paneles.py recorre cada panel con todas sus formas (leídas del esquema), la barra con todas y el dock en
cada posición. Comprueba que las listas de formas salen del esquema y que no se deja ninguna forma de barra."""
import importlib.util, re, sys, unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3]
T = (R / "dev/probar-paneles.py").read_text()


class ProbarPaneles(unittest.TestCase):
    def test_formas_del_esquema(self):
        ns = {"os": __import__("os"), "re": re, "json": __import__("json"), "D": str(R / "dev")}
        exec(re.search(r"def ops\(k\):.*?\n\n", T, re.S).group(0), ns)
        self.assertEqual(len(ns["ops"]("barraCara")), 17)
        self.assertIn("revista", ns["ops"]("hoyCara"))
        self.assertEqual(ns["ops"]("dockPosicion"), ["abajo", "izquierda", "derecha"])

    def test_devuelve_ajustes(self):
        self.assertIn("atexit.register(devolver)", T)
        self.assertIn("signal.SIGTERM", T)
