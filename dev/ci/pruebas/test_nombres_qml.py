"""Ningún componente de shell/componentes se llama igual que un archivo QML de un módulo (06/12/2026): el módulo importa
«../../componentes» y el nombre de fuera tapaba al suyo. Pasó con Miniatura (fondos) y el commit no arrancaba."""
import unittest
from pathlib import Path

SH = Path(__file__).resolve().parents[3] / "shell"


class NombresQml(unittest.TestCase):
    def test_sin_choques(self):
        comunes = {p.stem for p in (SH / "componentes").glob("*.qml")}
        choques = [str(p.relative_to(SH)) for p in (SH / "modulos").rglob("*.qml") if p.stem in comunes]
        self.assertEqual(choques, [], "se llaman como un componente común: " + ", ".join(choques))


if __name__ == "__main__":
    unittest.main()
