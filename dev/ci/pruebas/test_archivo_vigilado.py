"""22/12/2026: una nota o lista recién creada no se veía en la otra pantalla hasta reiniciar: un archivo que aún no existe no se vigila."""
import re, unittest
from pathlib import Path
R = Path(__file__).resolve().parents[3] / "shell"

class Vigilado(unittest.TestCase):
    def test_se_crea_sin_pisar(self):
        t = (R / "nucleo/ArchivoVigilado.qml").read_text(encoding="utf-8")
        self.assertIn("set -C", t); self.assertIn("fv.reload()", t); self.assertIn("ArchivoVigilado 1.0", (R / "nucleo/qmldir").read_text())

    def test_notas_y_tareas_lo_usan(self):
        for w in ("modulos/widgets/NotasW", "componentes/ListaTareas"):
            t = (R / f"{w}.qml").read_text(encoding="utf-8")
            self.assertIn("ArchivoVigilado {", t); self.assertIsNone(re.search(r"\bFileView\s*\{", t))

class FilasDeTareas(unittest.TestCase):
    def test_marcar_una_no_rehace_las_demas(self):
        import pathlib
        t = (pathlib.Path(__file__).resolve().parents[3] / "shell/componentes/ListaTareas.qml").read_text(encoding="utf-8")
        self.assertIn("model: ScriptModel { values: Object.keys(raiz.filas) }", t)
        # dos tareas con el mismo texto son dos filas, y cada una actúa sobre la suya
        self.assertIn('m[n["_" + x.t] + " " + x.t] = x', t)
        self.assertIn("raiz.quitar(fila.dato.i)", t)


if __name__ == "__main__": unittest.main()
