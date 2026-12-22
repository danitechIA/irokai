"""Pasar de un panel a otro sin cerrar (la barra se puede pulsar con un panel abierto) dejaba el primero borroso detrás del
segundo: la foto del fondo se hacía con el viejo aún en pantalla (2026-12-22). Ahora el que se va presta la suya, limpia."""
from pathlib import Path
import re, unittest, pathlib
SH = pathlib.Path(__file__).resolve().parents[3] / "shell"


class FondoEntrePaneles(unittest.TestCase):
    def setUp(self):
        self.p = (SH / "componentes/Panel.qml").read_text(encoding="utf-8")

    def test_se_pide_antes_de_capturar(self):
        self.assertIn("prestada = Paneles.pedirFoto(screen.name); capturar = !prestada", self.p)
        self.assertRegex(self.p, r"captureSource: [^\n]*ventana\.capturar \?")

    def test_quitar_el_monitor_con_un_panel_abierto(self):
        """La condición no mira «screen» en vivo: al desenchufar cambiaba mientras se decidía (Binding loop)."""
        t = (Path(__file__).resolve().parents[3] / "shell/componentes/Panel.qml").read_text()
        l = next(x for x in t.splitlines() if "bool enEstaPantalla" in x)
        self.assertNotIn("screen.name", l); self.assertIn("suPantalla", l)
        self.assertLess(t.index("suPantalla = screen"), t.index("nacido = true;"))

    def test_se_abre_una_sola_vez(self):
        """Un panel nace ya abierto: su apertura (pedir datos, animación…) corría dos veces, la primera a medio construir."""
        self.assertIn("function entrar() { prepararFoto();", self.p)
        self.assertRegex(self.p, r"onAbiertoChanged: \{ if \(!nacido\) return\n")
        self.assertIn("nacido = true; pegarTarjetas(); if (abierto) entrar() }", self.p)

    def test_no_se_queda_una_foto_vieja(self):
        """Se suelta al desaparecer el panel: la próxima vez el escritorio puede ser otro."""
        self.assertIn("onVisibleChanged: if (!visible) Paneles.soltarFoto(ventana)", self.p)
        self.assertRegex(self.p, r"Component\.onDestruction: \{ Paneles\.soltarFoto\(ventana\)")
        self.assertEqual(len(re.findall(r"source: ventana\.prestada \? foto : captura", self.p)), 2)


if __name__ == "__main__":
    unittest.main()
