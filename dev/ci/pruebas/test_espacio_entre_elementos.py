"""Auditoría 07/12/2026: «Espacio entre elementos» (espaciado) acababa en Estilo.hueco y no lo usaba nadie: el
deslizador no hacía nada. Ahora escala el aire entre bloques de los paneles (Estilo.aire; 8 = como siempre)."""
import re, unittest
from pathlib import Path

S = Path(__file__).resolve().parents[3] / "shell"
FUERA = {"barra", "dock", "widgets", "fondo", "marco", "esquinas", "osd", "aviso", "polkit", "captura", "anotar"}


class EspacioEntreElementos(unittest.TestCase):
    def test_aire(self):
        t = (S / "nucleo/Estilo.qml").read_text()
        self.assertIn("readonly property real aire: 0.5 + Ajustes.a.espaciado / 16", t)

    def test_paneles_lo_usan(self):
        usos, fijos = 0, []
        for f in (S / "modulos").rglob("*.qml"):
            if f.relative_to(S / "modulos").parts[0] in FUERA: continue
            t = f.read_text(); usos += t.count("* Estilo.aire)")
            fijos += [f.name for _ in re.finditer(r"\b(spacing|rowSpacing|columnSpacing): (8|10|12|14)\b(?!\.)", t)]
        self.assertGreater(usos, 100)
        self.assertEqual(fijos, [])
