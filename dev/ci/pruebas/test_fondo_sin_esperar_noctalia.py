"""Cambiar de fondo con Irokai Shell no espera la marca .ui-cambio: solo la deja la interfaz de Noctalia, así que con el
shell propio cada «irokai fondo» esperaba ~0,58 s enteros (el 70 % de lo que tardaba). 04/12/2026, trazado con bash -x."""
import re, unittest
from pathlib import Path

B = (Path(__file__).resolve().parents[3] / "bin/irokai").read_text(encoding="utf-8")


class FondoSinEsperarNoctalia(unittest.TestCase):
    def test(self):
        m = re.search(r'if pgrep -x noctalia >/dev/null; then\n\s+local i; for i in \$\(seq 100\); do \[ "\$marca" -nt', B)
        self.assertIsNotNone(m, "la espera de la marca tiene que ir solo con Noctalia en marcha")
        self.assertEqual(B.count('[ "$marca" -nt "$STATE/.rapido-ultimo" ]'), 1)


if __name__ == "__main__":
    unittest.main()
