"""Wallpaper picker (Super+N): regressions from 3.0.3 (white flash, flying wheel, no "Generate")."""
import pathlib
import unittest

SH = pathlib.Path(__file__).resolve().parents[3] / "shell"


class SelectorFondos(unittest.TestCase):
    def setUp(self):
        self.sel = (SH / "modulos/fondos/Selector.qml").read_text(encoding="utf-8")
        self.mini = (SH / "modulos/fondos/Miniatura.qml").read_text(encoding="utf-8")
        self.fondos = (SH / "servicios/Fondos.qml").read_text(encoding="utf-8")

    def test_fotograma_listo_no_reconstruye_la_lista(self):
        # reassigning "todos" rebuilt every card: blinking white while scrolling through animated wallpapers
        self.assertIn("raiz.fotogramaListo(fondo.o, salida)", self.fondos)
        self.assertNotIn("raiz.todos = raiz.todos.slice(); Qt.callLater(() => { f.m = s", self.fondos)
        self.assertIn("function onFotogramaListo(o, r)", self.mini)

    def test_miniatura_siempre_debajo_de_la_nitida(self):
        self.assertIn("id: imgN", self.mini)
        self.assertIn("readonly property string fuenteBase", self.mini)
        # no light card behind while loading
        self.assertIn('Image.Ready ? Paleta.capa : "transparent"', self.mini)

    def test_rueda_con_freno(self):
        self.assertIn("function pasoRueda(s) { if (frenoRueda.running) return", self.sel)
        self.assertNotIn("onPaso: (s) => panel.mover(-s)", self.sel)

    def test_sin_boton_generar(self):
        self.assertNotIn("generando", self.sel)


if __name__ == "__main__":
    unittest.main()
