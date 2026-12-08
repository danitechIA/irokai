"""Auditoría 07/12/2026: las filas de texto del Centro (Ciudad, Añadir un calendario, Guardar el escritorio de ahora)
salían como «no se llega a la fila con el ratón»: pruebaUI no contaba un TextInput como algo que se puede tocar."""
import unittest
from pathlib import Path

S = (Path(__file__).resolve().parents[3] / "shell/servicios/PruebaUI.qml").read_text()


class CamposTexto(unittest.TestCase):
    def test(self):
        i = S.index("function pulsable(it)"); trozo = S[i:i + 900]
        self.assertIn('n.indexOf("QQuickTextInput") === 0', trozo)
        self.assertIn("!it.readOnly", trozo)


if __name__ == "__main__":
    unittest.main()
