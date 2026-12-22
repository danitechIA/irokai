"""Cada «irokai …» que lanza el escritorio (botones, menús, Centro) tiene que existir en bin/irokai.
El botón de terminal de la barra Cápsula lanzaba «irokai kitty»: no hacía nada, y ninguna prueba lo veía."""
import re, unittest
from pathlib import Path

REPO = Path(__file__).resolve().parents[3]
LLAMADAS = (r'(?:\bIrokai\.ejecutar|\bIrokai\.enTerminal|\bP\.irokai|\bP\.terminal|\bC\.orden|\bCentro\.orden|\bacc\.irokai|\bacc\.terminal)\(\s*(?:[\w.!]+ \? )?\["([\w-]+)"',
            r'\b(?:C|Centro)\.ver\([^\[\n]*\["([\w-]+)"', r'\bP\.ver\([^\[\n]*\["([\w-]+)"',
            r'\[(?:raiz\.|S\.)?(?:Irokai\.)?bin, "([\w-]+)"')


def existentes():
    t = (REPO / "bin/irokai").read_text(encoding="utf-8")
    r = set()
    for caso in re.findall(r'^case "\$sub" in\n(.*?)^esac', t, re.S | re.M):
        for m in re.finditer(r"^    ([\w|áéíóúñ-]+)\)", caso, re.M): r |= set(m.group(1).split("|"))
    return r


class Ordenes(unittest.TestCase):
    def test_todas_existen(self):
        hay, vistas, malas = existentes(), 0, []
        self.assertGreater(len(hay), 60)
        for p in [*(REPO / "shell").rglob("*.qml"), *(REPO / "shell").rglob("*.js")]:
            t = p.read_text(encoding="utf-8")
            for er in LLAMADAS:
                for m in re.finditer(er, t):
                    vistas += 1
                    if m.group(1) not in hay: malas.append(f"{p.relative_to(REPO)}:{t[:m.start()].count(chr(10)) + 1} irokai {m.group(1)}")
        self.assertGreater(vistas, 80)
        self.assertEqual(malas, [])


if __name__ == "__main__":
    unittest.main()
