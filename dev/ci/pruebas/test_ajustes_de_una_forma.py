"""Auditoría 07/12/2026 (como la barra): ajustes que solo usa una forma de un panel salían en el Centro con cualquier
forma y no hacían nada. «Atmósfera en Hoy» solo la tiene la forma «completo»; los botones de los Ajustes rápidos, solo
la forma «Panel» (las otras traen los suyos): con otra forma sale una fila que lo explica y un botón para cambiar."""
import unittest
from pathlib import Path

S = Path(__file__).resolve().parents[3] / "shell"
F = (S / "modulos/centro/Filas.js").read_text()


class AjustesDeUnaForma(unittest.TestCase):
    def test_atmosfera(self):
        self.assertIn('{ k: "hoyAtmosfera", mostrarSi: (a) => a.hoyCara === "completo"', (S / "nucleo/Esquema.js").read_text())
        h = (S / "modulos/hoy").glob("Hoy*.qml")
        self.assertEqual([f.name for f in h if "hoyAtmosfera" in f.read_text()], ["Hoy.qml"])

    def test_botones_rapidos(self):
        self.assertIn('if ((A.a.rapidosCara || "panel") !== "panel")', F)
        self.assertIn('texto: "Usar la forma «Panel»", hacer: () => { A.a.rapidosCara = "panel" }', F)
        self.assertIn('if ((A.a.rapidosCara || "panel") === "panel") for (const b in RB)', F)
        r = (S / "modulos/rapidos")
        self.assertEqual(sorted(f.name for f in r.glob("Rapidos*.qml") if "rapidosBotones" in f.read_text()), ["Rapidos.qml"])
