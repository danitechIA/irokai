"""Auditoría 07/12/2026: «Listas en cascada» (listasCascada) solo valía en las filas del Centro; el lanzador y los
mosaicos de Inicio entraban en cascada aunque estuviera apagado."""
import re, unittest
from pathlib import Path

S = Path(__file__).resolve().parents[3] / "shell"


class ListasCascada(unittest.TestCase):
    def test_toda_cascada_obedece(self):
        for f in S.rglob("*.qml"):
            for l in f.read_text().splitlines():
                if re.search(r"PauseAnimation \{ duration: .*index|PauseAnimation \{ duration: .*orden", l):
                    self.assertIn("listasCascada", l, f"{f.name}: {l.strip()[:120]}")
