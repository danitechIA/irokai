"""Auditoría 07/12/2026 (clic real en «Velocidad del puntero»): al tocar dos opciones seguidas, la relectura del estado
lanzada tras la primera llegaba después del segundo clic y devolvía el control a la opción anterior. Una lectura que
empezó antes del último cambio se descarta."""
import re, unittest
from pathlib import Path

S = (Path(__file__).resolve().parents[3] / "shell/servicios/Centro.qml").read_text()


class LecturaVieja(unittest.TestCase):
    def test_marca_al_leer(self):
        self.assertRegex(S, r"function cargar\(\) \{[^\n]*lecturaDe = cambios; lector\.running = true")

    def test_cuenta_cambios(self):
        self.assertRegex(S, r"function ajuste\(clave, valor\) \{[\s\S]{0,600}?cambios\+\+; d = n")

    def test_descarta(self):
        self.assertIn("if (raiz.lecturaDe === raiz.cambios && text !== raiz.ultimoJson)", S)

    def test_siempre_relee_al_acabar_la_cola(self):
        self.assertRegex(S, r"if \(!cola\.length\) \{[\s\S]{0,120}cargar\(\)")


if __name__ == "__main__":
    unittest.main()
