import unittest, pathlib
R = pathlib.Path(__file__).resolve().parents[3] / "shell"

class EstiloTexto(unittest.TestCase):
    def test_barra_texto(self):
        t = (R / "modulos/barra/BarraTexto.qml").read_text()
        for x in ["readonly property bool abajo", "Estilo.fuenteMono", 'Reloj.fechaBarra("dddd"), Reloj.hora()', "bandejaAbierta", "Sistema.actualizaciones",
                  'Paneles.alternar("clima")', 'Paneles.alternar("sesion")']:
            self.assertIn(x, t)
        s = (R / "shell.qml").read_text()
        self.assertIn('Ajustes.a.barraCara === "texto"', s)
        self.assertIn("BarraTexto {}", s)

    def test_borde_de_color(self):
        self.assertIn('k: "panelBorde"', (R / "nucleo/Esquema.js").read_text())
        t = (R / "componentes/Tarjeta.qml").read_text()
        self.assertIn('Ajustes.a.panelBorde === "acento" ? Paleta.acento', t)
        self.assertRegex((R / "nucleo/Looks.js").read_text(), r'deLook = \[[^\]]*"panelBorde"')   # en deLook: se deshace al cambiar de look

    def test_look(self):
        l = (R / "nucleo/Looks.js").read_text()
        i = l.index('["ref-texto"'); b = l[i:l.index("}]", i)]
        for x in ['barraCara: "texto"', "barraAlto: 26", 'panelBorde: "acento"', "radio: 0", "sombras: false", "cristal: false"]:
            self.assertIn(x, b)

    def test_sesion_lista(self):
        t = (R / "modulos/sesion/Sesion_.qml").read_text()
        self.assertIn('readonly property bool lista: Ajustes.a.sesionCara === "lista"', t)
        self.assertIn("lista ? 300", t)
        self.assertIn('["lista", "Lista', (R / "nucleo/Esquema.js").read_text())
        l = (R / "nucleo/Looks.js").read_text(); i = l.index('["ref-texto"')
        self.assertIn('sesionCara: "lista"', l[i:l.index("}]", i)])

    def test_clima_tarjeta(self):
        t = (R / "modulos/hoy/Clima.qml").read_text()
        self.assertIn('readonly property bool tarjeta: Ajustes.a.climaCara === "tarjeta"', t)
        self.assertIn("Tiempo.datos.dias.slice(1, 4)", t)        # los tres días siguientes
        self.assertIn("visible: !panel.tarjeta", t)              # la cara de «Anillos» se oculta
        self.assertIn('k: "climaCara"', (R / "nucleo/Esquema.js").read_text())
        l = (R / "nucleo/Looks.js").read_text(); i = l.index('["ref-texto"')
        self.assertIn('climaCara: "tarjeta"', l[i:l.index("}]", i)])
        self.assertRegex(l, r'deLook = \[[^\]]*"climaCara"')   # se deshace al cambiar de look

    def test_lanzador_lista(self):
        t = (R / "modulos/lanzador/Lanzador.qml").read_text()
        self.assertIn('readonly property bool filas: cara === "lista"', t)
        self.assertNotIn("readonly property bool lista:", t)   # regresión: el id «lista» de la ListView la tapaba (siempre en filas)
        self.assertIn("readonly property bool enFilas: filas || imagen", t); self.assertIn("!panel.enFilas &&", t)   # sin rejilla: siempre en filas
        self.assertIn('["lista", "Lista"]', (R / "nucleo/Esquema.js").read_text())
        l = (R / "nucleo/Looks.js").read_text(); i = l.index('["ref-texto"')
        self.assertIn('lanzadorCara: "lista"', l[i:l.index("}]", i)])

if __name__ == "__main__":
    unittest.main()
