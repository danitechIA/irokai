import unittest, pathlib
R = pathlib.Path(__file__).resolve().parents[3] / "shell"

class EstiloMono(unittest.TestCase):
    def test_barra_mono(self):
        t = (R / "modulos/barra/BarraMono.qml").read_text()
        for x in ["readonly property bool abajo", "Estilo.fuenteMono", 'Paneles.registrar("barra"', "Sistema.medirDisco()",
                  "Reloj.hora()", "Temporizadores.proximo", "SystemTray.items", "switchxkblayout", "Bluetooth.alternar()"]:
            self.assertIn(x, t)
        s = (R / "shell.qml").read_text()
        self.assertIn('Ajustes.a.barraCara === "mono"', s)
        self.assertIn("BarraMono {}", s)
        self.assertIn('["mono", "Mono', (R / "nucleo/Esquema.js").read_text())

    def test_selector_sesgo(self):
        t = (R / "modulos/fondos/Selector.qml").read_text()
        self.assertIn('readonly property var vistas: ["carrusel", "panal", "sesgo"]', t)
        self.assertIn("function siguienteVista()", t)
        self.assertIn("maskEnabled: true", t)

    def test_look_y_ejemplo(self):
        l = (R / "nucleo/Looks.js").read_text()
        i = l.index('["ref-mono"'); bloque = l[i:l.index("}]", i)]
        for x in ['barraCara: "mono"', "barraOpacidad: 1", 'fuente: "JetBrainsMono Nerd Font"', 'musicaCara: "espectro"',
                  'musicaForma: "galleta"', 'fondosVista: "sesgo"']:
            self.assertIn(x, bloque)
        e = (R / "modulos/centro/Ejemplos.js").read_text()
        i = e.index('["ref-mono"'); ej = e[i:e.index("]]", i)]
        self.assertIn('variante: "galleta"', ej)

    def test_letra_mono_sin_jetbrains(self):
        # Irokai instala Maple Mono, no JetBrainsMono: sin ella el look tiene que seguir siendo monoespaciado
        e = (R / "nucleo/Estilo.qml").read_text()
        self.assertIn('"Maple Mono NF"', e)
        self.assertIn("/mono/i.test(Ajustes.a.fuente", e)

    def test_centro_seccion_parecidos(self):
        f = (R / "modulos/centro/Filas.js").read_text()
        self.assertIn('"MÁS ESTILOS · CTRL+Z DESHACE"', f)
        self.assertIn('Looks.lista.filter(l => l[0].indexOf("ref-") !== 0)', f)

    def test_parecidos_con_su_escritorio(self):
        e = (R / "modulos/centro/Ejemplos.js").read_text()
        for ref, nombre in (("ref-grupos", "Grupos"), ("ref-burbujas", "Burbujas"), ("ref-anillos", "Anillos"), ("ref-mono", "Mono")):
            self.assertIn('["' + ref + '", "' + nombre + '"', e)
        f = (R / "modulos/centro/Filas.js").read_text()
        self.assertIn("A.a.widgets = ej ? ej[6].map", f)

if __name__ == "__main__":
    unittest.main()
