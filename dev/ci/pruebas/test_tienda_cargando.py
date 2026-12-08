"""Tienda del Centro: «Reintentar» y el botón de recargar enseñan «Cargando…» al menos 0,6 s (la respuesta tarda 0,16 s
y parecía que no hacían nada; 04/12/2026, clic real)."""
import unittest
from pathlib import Path

B = Path(__file__).resolve().parents[3] / "shell"


class TiendaCargando(unittest.TestCase):
    def test(self):
        c = (B / "servicios/Centro.qml").read_text(encoding="utf-8")
        p = (B / "modulos/centro/CentroPanel.qml").read_text(encoding="utf-8")
        self.assertIn("property bool tiendaCargando: lectorTienda.running || tiendaMinimo.running", c)
        self.assertIn("function cargarTienda() { tiendaMinimo.restart();", c)
        self.assertIn('icono: S.Centro.tiendaCargando ? "󰔟" : "󰑐"; onPulsado: S.Centro.cargarTienda()', p)


if __name__ == "__main__":
    unittest.main()
