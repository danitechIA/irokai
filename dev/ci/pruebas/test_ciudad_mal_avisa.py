"""Auditoría 07/12/2026: con una ciudad que no existe, el Centro decía «Zaragoza» y el tiempo seguía siendo el de la
anterior sin avisar (el error solo salía sin datos guardados). La fila «Ciudad» enseña el error y de dónde es lo que se ve."""
import unittest
from pathlib import Path

F = (Path(__file__).resolve().parents[3] / "shell/modulos/centro/Filas.js").read_text()


class CiudadMalAvisa(unittest.TestCase):
    def test(self):
        fila = F[F.index('a("TIEMPO", "󰖐", "Ciudad"'):][:400]
        self.assertIn("S.Tiempo.error", fila)
        self.assertIn("se ve el de", fila)


if __name__ == "__main__":
    unittest.main()
