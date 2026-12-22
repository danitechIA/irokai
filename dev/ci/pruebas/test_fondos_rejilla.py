"""Selector de fondos, vista «Rejilla»: se elige en el Centro o con V, arriba y abajo cambian de fila y solo se crea si se ve."""
import re, unittest
from pathlib import Path
R = Path(__file__).resolve().parents[3] / "shell"
S = (R / "modulos/fondos/Selector.qml").read_text(encoding="utf-8")
E = (R / "nucleo/Esquema.js").read_text(encoding="utf-8")

class Rejilla(unittest.TestCase):
    def test_mismas_vistas_en_el_centro(self):
        panel = re.findall(r'"(\w+)"', re.search(r"property var vistas: \[(.*?)\]", S).group(1))
        linea = next(l for l in E.split("\n") if 'k: "fondosVista"' in l)
        self.assertEqual(panel, re.findall(r'\["(\w+)", "', linea.split("ops:")[1]))
        self.assertEqual(E.count('k: "fondosVista"'), 1)
    def test_filas(self):
        self.assertIn("enFilas ? moverFila(-1) : cambiarCategoria(-1)", S)
        self.assertIn("enFilas ? moverFila(1) : cambiarCategoria(1)", S)
        self.assertIn("panel.enFilas ? panel.moverFila(1) : panel.mover(1)", S)      # (también mientras buscas)
    def test_solo_si_se_ve(self):
        r = S[S.index("id: rejilla"):]; self.assertIn("model: visible ? panel.lista : []", r[:900])

if __name__ == "__main__": unittest.main()
