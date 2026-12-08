"""Texto de widgets sobre el fondo (saludo, reloj vertical, tiempo grande): blanco sobre fondos oscuros, casi negro
sobre fondos claros (Fondo.claridad, medida con ImageMagick). Antes siempre blanco: con un fondo claro no se leía."""
import re, shutil, subprocess, tempfile, unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3] / "shell"


class TextoSobreFondo(unittest.TestCase):
    def test_servicio(self):
        f = (R / "servicios/Fondo.qml").read_text(encoding="utf-8")
        self.assertIn('"-thumbnail", "32x32", "-colorspace", "gray", "-format", "%[fx:mean]", "info:"', f)
        self.assertIn("readonly property bool claroDetras: claridad > 0.62", f)

    def test_widgets_sin_blanco_fijo(self):
        for n in ("RelojW", "SaludoW", "TiempoW"):
            t = (R / f"modulos/widgets/{n}.qml").read_text(encoding="utf-8")
            self.assertIsNone(re.search(r"color: Qt\.rgba\(1, 1, 1, 0\.[5-9]\d*\)", t), n)
            self.assertIn("Fondo.tinta(", t)

    def test_dia_segun_el_fondo(self):
        cat = (R / "modulos/widgets/Catalogo.js").read_text(encoding="utf-8")
        self.assertIn('["colorTexto", "op", "Color de las letras", "auto", tintas]', cat)
        self.assertIn('Fondo.tinta(0.95) }', (R / "modulos/widgets/Dia.qml").read_text(encoding="utf-8"))
        # en el bloqueo el fondo va oscurecido: «auto» es blanco
        self.assertIn('colorTexto: w.colorTexto && w.colorTexto !== "auto" ? w.colorTexto : "blanco"',
                      (R / "modulos/bloqueo/Pantalla_.qml").read_text(encoding="utf-8"))

    @unittest.skipUnless(shutil.which("magick"), "sin ImageMagick")
    def test_medida(self):
        d = Path(tempfile.mkdtemp())
        for nombre, color, esperado in (("claro.png", "#f2f2ee", True), ("oscuro.png", "#202124", False)):
            subprocess.run(["magick", "-size", "200x100", f"xc:{color}", str(d / nombre)], check=True)
            v = float(subprocess.run(["magick", str(d / nombre) + "[0]", "-thumbnail", "32x32", "-colorspace", "gray",
                                      "-format", "%[fx:mean]", "info:"], capture_output=True, text=True, check=True).stdout)
            self.assertEqual(v > 0.62, esperado, (nombre, v))
        shutil.rmtree(d)


if __name__ == "__main__":
    unittest.main()
