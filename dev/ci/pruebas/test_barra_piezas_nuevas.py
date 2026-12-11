"""Bar pieces added on 2026-12-11 (gpu, disco, bateria, grabar, anotar) and the Noctalia-style bar settings
(capsule per piece, detached bar). Every catalogue piece must have a component in Barra.qml, and "irokai grabar"
must tell the shell when it starts and stops (the piece shows the elapsed time)."""
import re, unittest, pathlib
R = pathlib.Path(__file__).resolve().parents[3]


class PiezasNuevas(unittest.TestCase):
    def test_cada_pieza_del_catalogo_se_dibuja(self):
        cat = set(re.findall(r"^\s+(\w+):\s+\[\"", (R / "shell/modulos/barra/Piezas.js").read_text(), re.M))
        mapa = re.search(r"function pieza\(k\) \{(.*?)\}\)\[k\]", (R / "shell/modulos/barra/Barra.qml").read_text(), re.S).group(1)
        for k in ["gpu", "disco", "bateria", "grabar", "anotar"]:
            self.assertIn(k, cat)
        for k in cat:
            self.assertRegex(mapa, r"\b%s: c\w+" % k, k)

    def test_grabar_avisa_al_escritorio(self):
        t = (R / "lib/irokai/72-settings.sh").read_text()
        self.assertIn("qs_ipc grabacion empezar", t)
        self.assertIn("qs_ipc grabacion parar", t)
        self.assertIn('target: "grabacion"', (R / "shell/servicios/Grabacion.qml").read_text())

    def test_ajustes_de_forma_en_el_esquema(self):
        e = (R / "shell/nucleo/Esquema.js").read_text()
        for k in ["barraEspacio", "barraMargen", "barraMargenLados", "barraRadio", "barraSombra", "barraCapsulas",
                  "barraCapsulaRadio", "barraCapsulaAlto", "barraCapsulaRelleno", "barraCapsulaOpacidad", "barraCapsulaColor", "barraCapsulaBorde"]:
            self.assertIn('k: "%s"' % k, e)

    def test_marco_no_pinta_la_barra_despegada(self):
        self.assertIn("!Ajustes.a.barraMargen", (R / "shell/modulos/marco/Marco.qml").read_text())


if __name__ == "__main__":
    unittest.main()
