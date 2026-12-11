"""Music bars widget with "hide without music": hidden while paused too (a paused Spotify left a row of dots, 2026-12-11)."""
import unittest, pathlib
B = pathlib.Path(__file__).resolve().parents[3] / "shell/modulos/widgets/Barras.qml"


class SoloSonando(unittest.TestCase):
    def test_oculta_en_pausa(self):
        t = B.read_text()
        self.assertIn("Musica.actual.isPlaying", t)
        self.assertIn('visible: !Cat.opcion(datos, "soloConMusica") || mostrarMusica', t)


if __name__ == "__main__":
    unittest.main()
