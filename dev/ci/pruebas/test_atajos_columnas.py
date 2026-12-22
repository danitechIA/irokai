"""El panel de atajos reparte sus columnas según lo que haya que enseñar."""
import pathlib, unittest
T = (pathlib.Path(__file__).resolve().parents[3] / "shell/modulos/atajos/Atajos.qml").read_text(encoding="utf-8")


class Columnas(unittest.TestCase):
    def test_las_columnas_siguen_a_las_categorias(self):
        """Al buscar «vent» quedaba una columna de un tercio con los textos cortados."""
        self.assertIn("Math.min(categorias.length, ancho < 900 ? 2 : 3)", T)
        self.assertNotIn("(flujo.width - 32) / 3", T)

    def test_los_textos_largos_pasan_a_dos_lineas(self):
        self.assertIn("wrapMode: Text.Wrap; maximumLineCount: 2", T)

    def test_sin_resultados_lo_dice(self):
        self.assertIn('Idioma.t("Ningún atajo con «" + panel.q + "»")', T)

    def test_escape_borra_antes_de_cerrar(self):
        self.assertIn('if (text) text = ""; else Paneles.cerrar()', T)


if __name__ == "__main__": unittest.main()
