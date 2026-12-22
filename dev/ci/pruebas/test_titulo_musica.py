"""El título largo del widget de música pasa dos veces y descansa.

Se movía sin fin, también en pausa: redibujaba el escritorio en cada fotograma (5 % de un núcleo) y volvía de golpe."""
import unittest
from pathlib import Path

W = Path(__file__).resolve().parents[3] / "shell/modulos/widgets/MusicaW.qml"


class TituloMusica(unittest.TestCase):
    def test_descansa(self):
        t = W.read_text(encoding="utf-8")
        self.assertNotIn("Animation.Infinite", t)
        pasea = next(l for l in t.splitlines() if "readonly property bool pasea:" in l)
        for x in ("sobra > 0", "isPlaying", "aLaVista", "Rendimiento.efectos"):
            self.assertIn(x, pasea)
        self.assertIn("if (++t.vueltas >= 2) stop()", t)
        self.assertIn("onTextChanged: empezar()", t)       # la canción siguiente empieza desde el principio

    def test_en_silencio_no_se_rehacen_las_barras(self):
        t = (W.parents[2] / "servicios/Visualizador.qml").read_text(encoding="utf-8")
        self.assertIn("if (l === raiz._igual) return", t); self.assertIn('raiz.valores = []; raiz._igual = ""', t)


if __name__ == "__main__":
    unittest.main()
