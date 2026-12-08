"""Centro: si los datos releídos al abrir son los mismos, no se tocan (un objeto nuevo rehacía las 265 filas: ~230 ms con
el hilo principal parado al abrir la pestaña Barra, 04/12/2026). Un cambio puesto a mano (se ve antes de aplicarse) borra
lo recordado: si la orden falla, la relectura devuelve el valor de verdad."""
import unittest
from pathlib import Path

C = (Path(__file__).resolve().parents[3] / "shell/servicios/Centro.qml").read_text(encoding="utf-8")


class CentroSinReleerIgual(unittest.TestCase):
    def test(self):
        self.assertIn("raiz.cambios && text !== raiz.ultimoJson) { try { raiz.d = JSON.parse(text); raiz.ultimoJson = text } catch (e) {} }", C)
        self.assertIn('d = n; ultimoJson = ""', C)
        # ninguna otra asignación de «d» que se salte el olvido
        self.assertEqual(C.count(" d = n;"), 1)


if __name__ == "__main__":
    unittest.main()
