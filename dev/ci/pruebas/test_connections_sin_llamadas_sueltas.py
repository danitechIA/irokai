"""Sesión larga 04/12/2026: «ReferenceError: requestPaint is not defined» en Widgets.qml. Dentro de un Connections,
las funciones del padre (requestPaint, forceActiveFocus…) no se ven a secas: hay que llamarlas con el id."""
import re, unittest
from pathlib import Path

S = Path(__file__).resolve().parents[3] / "shell"
SUELTAS = r"(?<![\w.])(requestPaint|forceActiveFocus|positionViewAtIndex|positionViewAtBeginning|positionViewAtEnd)\("


class ConnectionsSinLlamadasSueltas(unittest.TestCase):
    def test_ninguna(self):
        malas = []
        for p in S.rglob("*.qml"):
            for n, l in enumerate(p.read_text(encoding="utf-8").splitlines(), 1):
                if re.search(r"\bConnections\s*\{", l) and "}" in l.split("Connections", 1)[1] and re.search(SUELTAS, l):
                    malas.append(f"{p.relative_to(S)}:{n}")
        self.assertEqual(malas, [])


if __name__ == "__main__":
    unittest.main()
