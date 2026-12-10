"""Auditoría de menús (07/12/2026): la carpeta de fondos solo se cambiaba con la terminal («irokai fondos carpeta») y
el ajuste fondosCarpeta del esquema no lo leía nadie. Ahora: Centro → Ajustes → Fondos → «Cambiar…» abre el selector
de carpetas (imagenes, modo «fondos») y «Usar como carpeta de fondos» llama a irokai fondos carpeta."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from fuente_cli import cli, cli_shell  # noqa: E402
import unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3]


class CarpetaFondosMenu(unittest.TestCase):
    def test_fila(self):
        self.assertIn('["Cambiar…", () => P.panel("imagenes", "fondos")]', (R / "shell/modulos/centro/Filas.js").read_text())

    def test_selector(self):
        t = (R / "shell/modulos/imagenes/ElegirImagen.qml").read_text()
        self.assertIn('readonly property bool paraFondos: Paneles.argumento === "fondos"', t)
        self.assertIn('Irokai.ejecutar(["fondos", "carpeta", carpeta])', t)
        self.assertIn('"Usar como carpeta de fondos"', t)

    def test_cli(self):
        self.assertIn('carpeta)   # fondos carpeta [path]', cli())

    def test_sin_ajuste_muerto(self):
        self.assertNotIn('k: "fondosCarpeta"', (R / "shell/nucleo/Esquema.js").read_text())
