"""22/12/2026: formas del indicador de escritorios (apps, goma, rayas), también en la barra vertical, que antes pintaba siempre puntos."""
import re, unittest
from pathlib import Path
R = Path(__file__).resolve().parents[3] / "shell"
P = (R / "modulos/barra/Escritorios.qml").read_text(encoding="utf-8")


class Formas(unittest.TestCase):
    def test_cada_opcion_se_dibuja(self):
        l = next(x for x in (R / "nucleo/Esquema.js").read_text(encoding="utf-8").split("\n") if 'k: "barraEscritorios",' in x)
        ops = re.findall(r'\["(\w+)", "', l)
        self.assertEqual(set(ops), {"puntos", "numeros", "kanji", "apps", "goma", "rayas", "nada"})
        for o in set(ops) - {"puntos", "nada"}: self.assertIn(f'=== "{o}"', P)
        for e in re.findall(r'barraEscritorios: "(\w+)"', (R / "nucleo/Ejemplos.js").read_text() + (R / "nucleo/Looks.js").read_text()): self.assertIn(e, ops)

    def test_una_app_que_reclama_se_ve_en_todas(self):
        self.assertIn("p.reclama ? Paleta.error", P); self.assertIn("marca: reclama ? Paleta.error", P)

    def test_la_barra_vertical_usa_la_misma_pieza(self):
        self.assertIn("Escritorios { anchors.horizontalCenter: parent.horizontalCenter; vertical: true", (R / "modulos/barra/BarraLateral.qml").read_text())

    def test_el_riel_tambien_las_dibuja(self):
        """El riel ignoraba el ajuste y el Centro lo escondía."""
        t = (R / "modulos/barra/BarraRiel.qml").read_text(encoding="utf-8")
        for o in ("numeros", "kanji", "apps", "goma", "rayas"): self.assertIn(f'capsula.forma === "{o}"', t)
        self.assertIn('visible: forma !== "nada"', t)
        l = next(x for x in (R / "nucleo/Esquema.js").read_text(encoding="utf-8").split("\n") if 'k: "barraEscritorios",' in x)
        self.assertNotIn('"riel"', l)


if __name__ == "__main__": unittest.main()
