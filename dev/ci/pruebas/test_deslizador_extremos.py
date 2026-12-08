"""Auditoría 07/12/2026 (prueba con el ratón): el deslizador de una fila del Centro redondeaba a múltiplos del paso
contados desde 0; con mínimo 0,25 y paso 0,02 («Opacidad de los paneles») el mínimo no se podía poner (daba 0,26)."""
import json, re, subprocess, unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3]
T = (R / "shell/modulos/centro/Fila.qml").read_text()


def valor(t, mn, mx, p):
    v = mn + t * (mx - mn)
    return round(min(mx, max(mn, mn + round((v - mn) / p) * p)) * 1000) / 1000


class DeslizadorExtremos(unittest.TestCase):
    def test_codigo(self):
        self.assertIn("raiz.f.min + Math.round((v - raiz.f.min) / p) * p", T)
        self.assertIn("Math.min(raiz.f.max, Math.max(raiz.f.min,", T)

    def test_todos_los_extremos(self):
        e = (R / "shell/nucleo/Esquema.js").read_text()
        for k, mn, mx, p in re.findall(r'k: "(\w+)".*?tipo: "num".*?min: ([\d.]+), max: ([\d.]+), paso: ([\d.]+)', e):
            mn, mx, p = float(mn), float(mx), float(p)
            self.assertEqual(valor(0, mn, mx, p), mn, k)
            self.assertEqual(valor(1, mn, mx, p), mx, k)
