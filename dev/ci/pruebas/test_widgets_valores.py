"""Widgets: la cuenta atrás de serie apunta al próximo 1 de enero (no a una fecha fija que caduca) y Música no falla sin reproductor."""
import re, unittest
from pathlib import Path

W = Path(__file__).resolve().parents[3] / "shell/modulos/widgets"


class WidgetsValores(unittest.TestCase):
    def test_cuenta_sin_fecha_fija(self):
        cat = (W / "Catalogo.js").read_text(encoding="utf-8")
        fecha = re.search(r'\["fecha", "texto", "[^"]*", "([^"]*)"\]', cat).group(1)
        self.assertEqual(fecha, "")                                   # antes «2027-01-01»: en 2027, «hace N días» del Año nuevo
        cuenta = (W / "CuentaW.qml").read_text(encoding="utf-8")
        self.assertIn("if (!t) return new Date(Reloj.fecha.getFullYear() + 1, 0, 1)", cuenta)

    def test_musica_sin_reproductor(self):
        m = (W / "MusicaW.qml").read_text(encoding="utf-8")
        self.assertNotRegex(m, r"source: parent\.visible \? raiz\.p\.")    # TypeError al irse el reproductor
        self.assertIn('source: parent.visible && raiz.p ? raiz.p.trackArtUrl : ""', m)


if __name__ == "__main__":
    unittest.main()
