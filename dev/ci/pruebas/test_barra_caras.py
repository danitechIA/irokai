"""Formas de la barra (barraCara, 05/12/2026): «auto» sigue al interruptor antiguo «Barra en islas», cada forma sabe si flota,
el esquema ofrece las mismas que entiende la barra y cada pieza del catálogo tiene su componente en Barra.qml (si no, una
pieza nueva como «visualizador» salía en el Centro pero la barra la ignoraba)."""
import json, re, shutil, subprocess, unittest
from pathlib import Path

SH = Path(__file__).resolve().parents[3] / "shell"
JS = r"""
const vm = require("vm"), fs = require("fs"); const c = {}
vm.runInNewContext(fs.readFileSync(process.argv[1], "utf8").replace(".pragma library", "") + ";this.cara = cara; this.flota = flota; this.cat = catalogo", c)
const r = [c.cara({ barraCara: "auto", barraFlotante: true }), c.cara({ barraCara: "auto", barraFlotante: false }), c.cara({}),
           c.cara({ barraCara: "pildoras", barraFlotante: false }), c.cara(null), ["menus", "islas", "pildoras", "fina"].map(c.flota)]
console.log(JSON.stringify({ r, piezas: Object.keys(c.cat) }))
"""


class BarraCaras(unittest.TestCase):
    def test(self):
        node = shutil.which("node")
        if not node: self.skipTest("sin node")
        out = subprocess.run([node, "-e", JS, str(SH / "modulos/barra/Piezas.js")], capture_output=True, text=True, timeout=10)
        self.assertEqual(out.stderr, "")
        d = json.loads(out.stdout)
        self.assertEqual(d["r"], ["islas", "menus", "menus", "pildoras", "menus", [False, True, True, False]])
        barra = (SH / "modulos/barra/Barra.qml").read_text(encoding="utf-8")
        mapa = re.search(r"return \(\{(.*?)\}\)\[k\]", barra, re.S).group(1)
        for p in d["piezas"]:
            self.assertRegex(mapa, rf"\b{p}: c[A-Z]", f"la pieza «{p}» no tiene componente en Barra.qml")
        esq = (SH / "nucleo/Esquema.js").read_text(encoding="utf-8")
        ops = re.findall(r'\["([a-z]+)", "', re.search(r'k: "barraCara".*?\]\](?:, av: true)? \}', esq, re.S).group(0))
        self.assertTrue({"auto", "menus", "islas", "pildoras", "fina", "riel", "grupos"} <= set(ops))


    def test_hoy_caras(self):
        # «Panel Hoy» con dos caras: el esquema ofrece las que Hoy.qml sabe pintar y la revista existe
        esq = (SH / "nucleo/Esquema.js").read_text(encoding="utf-8")
        ops = re.findall(r'\["([a-z]+)", "', re.search(r'k: "hoyCara".*?\]\](?:, av: true)? \}', esq, re.S).group(0))
        self.assertTrue({"completo", "pestanas", "revista"} <= set(ops))
        hoy = (SH / "modulos/hoy/Hoy.qml").read_text(encoding="utf-8")
        self.assertIn('Ajustes.a.hoyCara === "revista"', hoy)
        self.assertIn("HoyRevista {", hoy)
        self.assertTrue((SH / "modulos/hoy/HoyRevista.qml").is_file())


    def test_panel_fondo(self):
        # «Detrás del panel» (06/12/2026): con «panel» solo se desenfoca lo que hay bajo la tarjeta y NO se pausa el
        # desenfoque de Hyprland (el escritorio sigue a la vista); los paneles que no son tarjeta siguen tapando todo
        esq = (SH / "nucleo/Esquema.js").read_text(encoding="utf-8")
        ops = re.findall(r'\["([a-z]+)", "', re.search(r'k: "panelFondo".*?\]\](?:, av: true)? \}', esq, re.S).group(0))
        self.assertEqual(sorted(ops), ["panel", "pantalla"])
        pan = (SH / "componentes/Panel.qml").read_text(encoding="utf-8")
        self.assertIn('Ajustes.a.panelFondo === "panel"', pan)
        self.assertIn("ventana.hayFoto && !ventana.soloDetras", pan)   # el cristal de pantalla completa no sale
        self.assertIn("visible: ventana.soloDetras && ventana.cristalPropio", pan)
        for f in ("vista/Vista.qml", "letras/LetrasPanel.qml", "rueda/Rueda.qml", "fondos/Selector.qml"):
            self.assertIn("cristalSolo: false", (SH / "modulos" / f).read_text(encoding="utf-8"), f)


    def test_todas_las_caras_se_usan(self):
        # «cualquier escritorio» (06/12/2026): cada parte tiene caras (<parte>Cara en el esquema). Cada una tiene que leerla
        # algún QML/JS del shell; si no, saldría en el Centro y en los perfiles sin cambiar nada
        esq = (SH / "nucleo/Esquema.js").read_text(encoding="utf-8")
        caras = re.findall(r'\{ k: "([a-zA-Z]+Cara)"', esq)
        self.assertGreaterEqual(len(caras), 3)
        codigo = "\n".join(f.read_text(encoding="utf-8") for f in SH.rglob("*") if f.suffix in (".qml", ".js") and f.name != "Esquema.js")
        for k in caras:
            self.assertRegex(codigo, rf"\b(Ajustes\.a|a)\.{k}\b", f"«{k}» no lo lee ninguna pieza")


    def test_adornos_quietos(self):
        # las estrellas de los paneles son puntos fijos: nada que se repinte con el panel abierto
        q = (SH / "componentes/Estrellas.qml").read_text(encoding="utf-8")
        for malo in ("Timer", "Animation", "Behavior"):
            self.assertNotIn(malo, q)
        # la mascota solo se mueve con la música y a la vista
        m = (SH / "componentes/Mascota.qml").read_text(encoding="utf-8")
        self.assertIn("running: g.despierto && g.visible && Rendimiento.efectos", m)
        # el panel de música suelta la letra y el espectro al destruirse
        mp = (SH / "modulos/musica/MusicaPanel.qml").read_text(encoding="utf-8")
        self.assertIn("if (pideLetra) Letras.usuarios -= 1", mp)
        self.assertIn("if (pideEspectro) Visualizador.usuarios -= 1", mp)


    def test_barra_lateral(self):
        # barraPosicion izquierda/derecha → BarraLateral (y no la de siempre ni la segunda); los paneles dejan su hueco
        e = (SH / "nucleo/Esquema.js").read_text(encoding="utf-8")
        self.assertIn('["izquierda", "Izquierda (vertical)"], ["derecha", "Derecha (vertical)"]', e)
        sh = (SH / "shell.qml").read_text(encoding="utf-8")
        self.assertIn("model: barraLateral || barraPropia ? [] : pantallasBarra; Barra {}", sh); self.assertIn("barraPropia: barraGrupos || ", sh)
        self.assertIn("model: barraLateral && !barraRiel ? pantallasBarra : []; BarraLateral {}", sh)
        self.assertIn("!barraLateral && !barraPropia ? pantallasBarra : []; Barra { segunda: true }", sh)
        b = (SH / "modulos/barra/BarraLateral.qml").read_text(encoding="utf-8")
        for k in ('"notificaciones" : "hoy")', 'Paneles.alternar("musica")', 'Paneles.alternar("rapidos")', 'Paneles.alternar("sesion")', "QsMenuAnchor", "exclusiveZone"):
            self.assertIn(k, b)
        pa = (SH / "componentes/Panel.qml").read_text(encoding="utf-8")
        self.assertIn("ventana.margen / 2 + ventana.huecoIzq", pa)
        for f in ("modulos/hoy/Hoy.qml", "modulos/rapidos/Rapidos.qml", "modulos/musica/MusicaPanel.qml"):
            self.assertRegex((SH / f).read_text(encoding="utf-8"), r'desde: (Ajustes\.a\.hoyCara === "pestanas"[^?]*\? "arriba" : )?Ajustes\.a\.barraPosicion', f)


    def test_marco_pantalla(self):
        # marco opcional: no recibe clics, reserva su sitio, no se pinta bajo una barra pegada y se esconde a pantalla completa
        m = (SH / "modulos/marco/Marco.qml").read_text(encoding="utf-8")
        self.assertGreaterEqual(m.count("mask: Region {}"), 2)
        self.assertIn("exclusiveZone: raiz.g", m)
        self.assertIn("visible: !Rendimiento.pantallaCompleta", m)
        self.assertIn("fillRule: ShapePath.OddEvenFill", m)
        self.assertIn("raiz.pegada && !raiz.pintaBarra && !Ajustes.a.barraAutoOcultar ? raiz.barra : 0", m)
        self.assertIn("readonly property bool pintaBarra: pegada && !Ajustes.a.barraAutoOcultar", m)   # frame and attached bar: one shape
        for t in ("Timer", "Animation"):
            self.assertNotIn(t, m)
        sh = (SH / "shell.qml").read_text(encoding="utf-8")
        self.assertIn("Ajustes.a.marcoPantalla ? Quickshell.screens : []; Marco {}", sh)


    def test_visualizador_seda_aurora(self):
        # caras nuevas del widget de barras de música: están en el catálogo y se dibujan dentro del lienzo que gira
        c = (SH / "modulos/widgets/Catalogo.js").read_text(encoding="utf-8")
        self.assertIn('["seda", "Seda"], ["aurora", "Aurora"]', c)
        b = (SH / "modulos/widgets/Barras.qml").read_text(encoding="utf-8")
        self.assertLess(b.index("id: lienzo"), b.index("id: seda"))
        self.assertLess(b.index("id: seda"), b.index("// ring: the bands"))
        self.assertIn("raiz.redondo || raiz.suave ? 0 : raiz.n", b)


    def test_lanzador_caras(self):
        l = (SH / "modulos/lanzador/Lanzador.qml").read_text(encoding="utf-8")
        self.assertIn("readonly property bool soloBusqueda: spot && consulta === \"\"", l)
        self.assertIn("visible: !rejillaApps.visible && !panel.soloBusqueda", l)
        self.assertIn("arribaFijo: spot ? 0.22 : -1", l)
        self.assertIn('desde: columna ? (Ajustes.a.barraPosicion === "derecha" ? "derecha" : "izquierda") : cajon ? "abajo" : ', l)
        self.assertIn("ventana.arribaFijo >= 0 ? ventana.height * ventana.arribaFijo", (SH / "componentes/Panel.qml").read_text(encoding="utf-8"))


    def test_reloj_galleta(self):
        # la forma se calcula una vez (depende solo del tamaño): nada de temporizadores ni animaciones propias
        r = (SH / "modulos/widgets/RelojW.qml").read_text(encoding="utf-8")
        i = r.index("id: galleta"); bloque = r[i:r.index("// Analogue", i)]
        self.assertIn("PathSvg { path: galleta.borde }", bloque)
        for t in ("Timer", "Animation", "Behavior"): self.assertNotIn(t, bloque)
        self.assertIn('["galleta", "Galleta"]', (SH / "modulos/widgets/Catalogo.js").read_text(encoding="utf-8"))


    def test_miniaturas_de_escritorios(self):
        # las tarjetas de looks y ejemplos llevan su miniatura dibujada (no capturas: sirve para cualquier combinación)
        f = (SH / "modulos/centro/Filas.js").read_text(encoding="utf-8")
        self.assertIn("mini: { aj: l[4], colores: l[3], widgets: [] }", f)
        self.assertIn("widgets: e[6] }", f)
        c = (SH / "modulos/centro/CentroPanel.qml").read_text(encoding="utf-8")
        self.assertIn("MiniEscritorio { visible: !!mo.f.mini", c)
        m = (SH / "componentes/MiniEscritorio.qml").read_text(encoding="utf-8")
        for k in ("barraPosicion", "marcoPantalla", "widgetsCaja", "dockAutoOcultar", "pildoras"):
            self.assertIn(k if k != "pildoras" else "pildoras:", m)   # la tabla de formas: pildoras → piezas
        for t in ("Timer", "Animation", "Image {"): self.assertNotIn(t, m)


    def test_isla_de_musica(self):
        b = (SH / "modulos/barra/Barra.qml").read_text(encoding="utf-8")
        self.assertIn("isla: cIslaMusica", b)
        i = b.index("Component { id: cIslaMusica"); bloque = b[i:b.index("Component { id: cLanzador", i)]
        # crece solo al pasar el ratón; el progreso solo se refresca abierta y sonando
        self.assertRegex(bloque, r"implicitWidth: filaIm\.implicitWidth \+ \(abierta \?")   # mide lo que su contenido: con 360 fijos quedaba un hueco
        self.assertIn("running: im.abierta && im.r && im.r.isPlaying", bloque)
        self.assertIn("running: !!im.r && im.r.isPlaying && Rendimiento.efectos", bloque)
        self.assertIn('isla:', (SH / "modulos/barra/Piezas.js").read_text(encoding="utf-8"))


    def test_forma_de_la_caratula(self):
        m = (SH / "modulos/musica/MusicaPanel.qml").read_text(encoding="utf-8")
        self.assertIn("readonly property string forma: Ajustes.a.musicaForma", m)
        self.assertIn("maskSource: mascaraGalleta", m)
        # las capas de la máscara solo existen con la galleta puesta
        self.assertEqual(m.count("layer.enabled: parent.visible"), 2)
        self.assertIn("Formas.galleta(width, 9, 0.055, 4)", (SH / "modulos/widgets/RelojW.qml").read_text(encoding="utf-8"))


    def test_avisos_pildora(self):
        a = (SH / "modulos/notificaciones/Aviso.qml").read_text(encoding="utf-8")
        # la píldora es solo para emergentes; al pasar el ratón, escribiendo o si es crítico se ve la tarjeta entera
        self.assertIn('viva && Ajustes.a.notifCara === "pildora" && !encima && !escribiendo && !critica', a)
        # el MouseArea va encima de la píldora (si no, no se abriría al pasar)
        self.assertLess(a.index("visible: raiz.pildora; radius: height / 2"), a.index("id: zona"))


    def test_paneles_pegados(self):
        pa = (SH / "componentes/Panel.qml").read_text(encoding="utf-8")
        self.assertIn('Ajustes.a.panelPegado && ["arriba", "abajo", "izquierda", "derecha"].indexOf(desde) >= 0 ? desde : ""', pa)
        self.assertIn("pegarTarjetas()", pa)
        # el sitio de la barra y el marco se calcula como sus exclusiveZone (Barra.qml / BarraLateral.qml / Marco.qml)
        self.assertIn("Ajustes.a.barraAlto + 10 : Ajustes.a.barraAlto) + (flota ? 12 :", pa)
        self.assertIn("if (Ajustes.a.marcoPantalla) r = Math.max(r, Ajustes.a.marcoGrosor)", pa)
        self.assertEqual(pa.count('ventana.pegadaLado === "arriba" || ventana.pegadaLado === "izquierda" ? 0 : radius'), 1)
        for f in ("componentes/Tarjeta.qml", "componentes/Chaflan.qml"):
            self.assertIn('pegada === "arriba"', (SH / f).read_text(encoding="utf-8"), f)
        self.assertIn('objectName: "tarjeta"', (SH / "componentes/Tarjeta.qml").read_text(encoding="utf-8"))


    def test_bloqueo_caras(self):
        b = (SH / "modulos/bloqueo/Pantalla_.qml").read_text(encoding="utf-8")
        self.assertIn("readonly property string cara: Ajustes.a.bloqueoCara", b)
        # todo lo de arriba sigue la alineación del estilo (centrado o a la izquierda)
        i = b.index("id: arriba"); j = b.index("anchors.bottom: parent.bottom; anchors.bottomMargin: raiz.cara", i)
        self.assertNotIn("Layout.alignment: Qt.AlignHCenter", b[i:j])
        # en revista, la contraseña por encima de los botones de apagar de la esquina
        self.assertIn("raiz.margenCara + 56", b)


class ElegirForma(unittest.TestCase):
    """Tras «Riel» (vertical) cualquier otra forma dejaba la barra lateral: parecía que elegir no hacía nada (22/12/2026)."""
    def encajar(self, pos, cara, k):
        import json, re, subprocess
        t = (Path(__file__).resolve().parents[3] / "shell/nucleo/Ajustes.qml").read_text()
        f = re.search(r"    function encajar\(k\) \{.*?\n    \}", t, re.S).group(0)
        js = f"const objeto={json.dumps({'barraPosicion': pos, 'barraCara': cara})};{f};encajar({json.dumps(k)});console.log(objeto.barraPosicion+' '+objeto.barraCara)"
        return subprocess.run(["node", "-e", js], capture_output=True, text=True, check=True).stdout.strip()

    def test_forma_y_lado(self):
        for pos, cara, k, bien in (("izquierda", "muesca", "barraCara", "arriba muesca"), ("derecha", "tareas", "barraCara", "abajo tareas"),
                                   ("abajo", "mono", "barraCara", "abajo mono"), ("arriba", "riel", "barraCara", "izquierda riel"),
                                   ("derecha", "riel", "barraCara", "derecha riel"), ("izquierda", "auto", "barraCara", "izquierda auto"),
                                   ("izquierda", "menus", "barraPosicion", "izquierda menus"), ("arriba", "riel", "barraPosicion", "arriba auto")):
            self.assertEqual(self.encajar(pos, cara, k), bien, (pos, cara, k))


if __name__ == "__main__":
    unittest.main()
