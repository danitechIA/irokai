"""Auditoría 07/12/2026: «Espacio entre elementos» (Estilo.hueco) y «Títulos» (Estilo.pesoTitulos) salían de un ajuste
pero no los usaba nadie: el Centro los cambiaba y no pasaba nada. Toda propiedad de Estilo/Paleta/Rendimiento hecha de
un ajuste (Ajustes.a.x) tiene que usarse fuera de su archivo."""
import re, unittest
from pathlib import Path

S = Path(__file__).resolve().parents[3] / "shell"


class AjustesDeEstiloUsados(unittest.TestCase):
    def test(self):
        todo = {f: f.read_text() for f in S.rglob("*.qml")} | {f: f.read_text() for f in S.rglob("*.js")}
        sin_uso = []
        for nombre in ("Estilo", "Paleta", "Rendimiento"):
            src = (S / "nucleo" / f"{nombre}.qml").read_text()
            for prop in re.findall(r"readonly property \w+ (\w+): [^\n]*Ajustes\.a\.\w+", src):
                fuera = any(re.search(rf"\b{nombre}\.{prop}\b", t) for f, t in todo.items() if f.name != f"{nombre}.qml")
                dentro = len(re.findall(rf"\b{prop}\b", src)) > 1      # (otra propiedad del mismo archivo lo usa)
                if not fuera and not dentro: sin_uso.append(f"{nombre}.{prop}")
        self.assertEqual(sin_uso, [])

    def test_titulos(self):
        n = sum(t.count("font.weight: Estilo.pesoTitulos") for t in (f.read_text() for f in S.rglob("*.qml")))
        self.assertGreaterEqual(n, 10)
