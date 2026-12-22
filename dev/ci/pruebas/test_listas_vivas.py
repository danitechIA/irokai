"""Un Repeater cuyo modelo es una lista con lecturas vivas (CPU, colores, si suena) destruye y rehace todas sus piezas en cada
cambio. Se le da la longitud (o una lista fija) y cada pieza lee lo suyo. Ver OPTIMIZAR.md."""
import re, unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3] / "shell"
VIVO = re.compile(r"\b(?:Paleta|Sistema|Sonido|Red|Reloj|Tiempo|Grabacion|Bateria|Enfoque|Musica|Uso)\.\w+|isPlaying|\.position\b")


def listas(s):
    """(línea, texto) de cada «model: [ … ]» o «model: { … }»."""
    for m in re.finditer(r"\bmodel: *[\[{]", s):
        i = j = m.end() - 1; d = 0
        while j < len(s):
            d += (s[j] in "[{(") - (s[j] in "]})")
            if d == 0: break
            j += 1
        yield s[:i].count("\n") + 1, s[i:j + 1]


class ListasVivas(unittest.TestCase):
    def test_ningun_modelo_con_lecturas(self):
        malas = []
        for f in sorted(R.rglob("*.qml")):
            for n, t in listas(f.read_text(encoding="utf-8")):
                v = VIVO.findall(re.sub(r"\(\) *=> *[^,\]]*", "", t))      # lo de dentro de una función no se vigila
                if v: malas.append(f"{f.relative_to(R)}:{n} {sorted(set(v))}")
        self.assertEqual(malas, [])


if __name__ == "__main__":
    unittest.main()
