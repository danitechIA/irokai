"""Pulido del 22/12/2026: el selector de imágenes se maneja entero con el teclado, desconectar la Wi-Fi avisa si falla y el
widget Batería de un equipo sin batería dice «Enchufado» en vez de una raya."""
import unittest
from pathlib import Path
R = Path(__file__).resolve().parents[3] / "shell"
def lee(f): return (R / f).read_text(encoding="utf-8")

class Teclas(unittest.TestCase):
    def test_selector(self):
        t = lee("modulos/imagenes/ElegirImagen.qml")
        for k in ("Left", "Right", "Up", "Down", "Tab", "Backspace", "Return"):
            self.assertIn(f"Qt.Key_{k}:", t)
        self.assertIn('elegir(imagenes.get(rejilla.currentIndex, "filePath"))', t)

    def test_desconectar_avisa(self):
        t = lee("servicios/Red.qml")
        self.assertNotIn('execDetached(["nmcli", "connection", "down"', t)
        self.assertIn('Idioma.t("No se pudo desconectar")', t)

    def test_bateria_sin_raya(self):
        self.assertNotIn('"—"', lee("modulos/widgets/BateriaW.qml"))

    def test_contrasena_sigue_las_esquinas(self):
        self.assertIn("Estilo.radioPeq", lee("modulos/polkit/PolkitTarjeta.qml"))

if __name__ == "__main__": unittest.main()
