"""Aviso con un texto enorme (auditoría de robustez, 05/12/2026): «aviso mostrar» con 20.000 letras ensanchaba el aviso a
183.000 px; su sombra pedía una capa mayor que la textura máxima (16.384) y Mesa tumbaba el escritorio (SIGSEGV en
dri2_query_image). Ahora el aviso tiene un ancho máximo, una línea con «…» y el texto se recorta al llegar."""
import unittest
from pathlib import Path

S = Path(__file__).resolve().parents[3] / "shell"


class AvisoTextoEnorme(unittest.TestCase):
    def test_ancho_maximo(self):
        t = (S / "modulos/aviso/Toast.qml").read_text(encoding="utf-8")
        self.assertIn("implicitWidth: Math.min(maxAncho,", t)
        self.assertEqual(t.count("elide: Text.ElideRight; maximumLineCount: 1"), 2)

    def test_recorte(self):
        a = (S / "servicios/Avisos.qml").read_text(encoding="utf-8")
        self.assertIn('titulo = String(t || "").slice(0, 160); texto = String(x || "").slice(0, 240)', a)


if __name__ == "__main__":
    unittest.main()
