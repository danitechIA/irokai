"""La miniatura del Centro sabe dibujar todas las caras de barra del esquema (si no, el perfil sale sin barra)."""
import re
import unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3] / "shell"


class MiniaturaFormas(unittest.TestCase):
    def test_todas_las_caras_tienen_forma(self):
        esq = (R / "nucleo/Esquema.js").read_text()
        linea = next(l for l in esq.splitlines() if 'k: "barraCara"' in l)
        i = esq.index(linea); bloque = esq[i:esq.index("\n    {", i + 1)]
        caras = set(re.findall(r'\["([a-z0-9]+)",', bloque)) - {"auto"}
        mini = (R / "componentes/MiniEscritorio.qml").read_text()
        tabla = mini[mini.index("readonly property string forma"):mini.index('[cara] || "pegada"')]
        for c in caras:
            self.assertRegex(tabla, r"\b%s:\s*\"" % c, f"barraCara «{c}» no tiene forma en la miniatura")
        for f in ("capsula", "muesca", "piezas", "flotante", "fina"):
            self.assertIn('m.forma === "%s"' % f, mini)

    def test_panel_con_su_forma(self):
        mini = (R / "componentes/MiniEscritorio.qml").read_text()
        for x in ("id: panelMini", "m.aj.panelBorde", "m.aj.panelOrejas", "m.aj.radio"):
            self.assertIn(x, mini)


if __name__ == "__main__":
    unittest.main()
