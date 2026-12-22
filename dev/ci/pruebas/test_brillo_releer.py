"""Ajustes rápidos: el deslizador de brillo lee el brillo de verdad al abrirse. Antes se quedaba con el del arranque
y, si otro programa lo cambiaba (brightnessctl, hypridle), mostraba un 100 % con la pantalla al 26 % (04/12/2026)."""
import unittest
from pathlib import Path

B = Path(__file__).resolve().parents[3] / "shell"


class BrilloReleer(unittest.TestCase):
    def test(self):
        p = (B / "servicios/Pantalla.qml").read_text(encoding="utf-8")
        r = (B / "modulos/rapidos/Rapidos.qml").read_text(encoding="utf-8")
        self.assertIn("function releerBrillo() { if (!leerBrillo.running) leerBrillo.running = true; if (!leerTeclado.running) leerTeclado.running = true }", p)
        self.assertIn("id: leerTeclado", p)

    def test_teclado_vuelve_a_tu_nivel(self):
        p = (B / "servicios/Pantalla.qml").read_text(encoding="utf-8")
        r = (B / "modulos/rapidos/Rapidos.qml").read_text(encoding="utf-8")
        self.assertIn("luzTeclado(tecladoNivel > 0 ? 0 : (tecladoUltimo || tecladoMax))", p)
        self.assertIn("onIconoPulsado: Pantalla.alternarTeclado()", r)
        self.assertIn('else if (v === "alternar") raiz.alternarTeclado()', p)
        self.assertIn("id: leerBrillo", p)
        abrir = r[r.index("onAbriendo:"):r.index("onAbriendo:") + 400]
        self.assertIn("Pantalla.releerBrillo()", abrir)


if __name__ == "__main__":
    unittest.main()
