"""Auditoría 07/12/2026: el widget «Día» tenía dos filas «Tamaño» (la escala del widget entero y el tamaño de su letra);
no se distinguían, y la prueba con el ratón daba con la primera. Ninguna opción de un tipo de widget puede llamarse
igual que las filas comunes a todos (Filas.js)."""
import re, unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3]
FILAS = (R / "shell/modulos/centro/Filas.js").read_text()
CAT = (R / "shell/modulos/widgets/Catalogo.js").read_text()


class FilasSinRepetir(unittest.TestCase):
    def test(self):
        comunes = set(re.findall(r'add\("widgets", sec, "[^"]*", "([^"]+)"', FILAS))
        self.assertIn("Escala del widget", comunes)
        propias = set(re.findall(r'\["\w+", "(?:num|si|op|texto)", "([^"]+)"', CAT))
        self.assertTrue(propias)
        self.assertEqual(comunes & propias, set())


if __name__ == "__main__":
    unittest.main()
