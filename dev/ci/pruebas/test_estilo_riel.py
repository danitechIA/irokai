"""Perfil «Riel» (06/12/2026): barra «riel» vertical unida al marco, paneles pegados con «orejas» (las
esquinas cóncavas donde el panel se une al marco), iconos Material Symbols (Icono traduce el glifo Nerd a su nombre
Material), menú de apagar en columna y «Hoy» con pestañas. Todo dibujado con código propio; solo se
miran medidas y colores."""
import json, re, shutil, subprocess, unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3]
SH = R / "shell"


def leer(f): return (SH / f).read_text(encoding="utf-8")


def node(js, *args):
    n = shutil.which("node")
    if not n: raise unittest.SkipTest("sin node")
    r = subprocess.run([n, "-e", js, *map(str, args)], capture_output=True, text=True, timeout=10)
    if r.returncode: raise AssertionError(r.stderr)
    return json.loads(r.stdout)


class EstiloRiel(unittest.TestCase):
    def test_iconos_material(self):
        d = node(r"""const vm = require("vm"), fs = require("fs"); const c = {}
            vm.runInNewContext(fs.readFileSync(process.argv[1], "utf8").replace(".pragma library", "") + ";this.t = tabla; this.n = nombre", c)
            console.log(JSON.stringify({ n: Object.keys(c.t).length, nombres: Object.values(c.t), apagar: c.n("󰐥"), nada: c.n("zz"), vacio: c.n("") }))""",
            SH / "nucleo/IconosMaterial.js")
        self.assertGreater(d["n"], 150)
        self.assertEqual(d["apagar"], "power_settings_new")
        self.assertEqual(d["nada"], ""); self.assertEqual(d["vacio"], "")
        for n in d["nombres"]: self.assertRegex(n, r"^[a-z0-9_]+$")
        ico = leer("componentes/Icono.qml")
        self.assertIn('Ajustes.a.iconos === "material"', ico)
        self.assertIn("Material Symbols Rounded", ico)
        self.assertTrue((R / "share/fuentes/MaterialSymbolsRounded.ttf").is_file())
        self.assertTrue((R / "share/fuentes/Rubik.ttf").is_file())
        legal = (R / "LEGAL.md").read_text(encoding="utf-8")
        self.assertIn("Material Symbols", legal); self.assertIn("Rubik", legal)

    def test_apps_iconos(self):
        d = node(r"""const vm = require("vm"), fs = require("fs"); const c = {}
            vm.runInNewContext(fs.readFileSync(process.argv[1], "utf8").replace(".pragma library", "") + ";this.de = de", c)
            console.log(JSON.stringify([c.de("kitty"), c.de("firefox"), c.de("code"), c.de("algo-raro"), c.de("")]))""",
            SH / "nucleo/AppsIconos.js")
        self.assertEqual(d[0], "terminal")
        for n in d: self.assertRegex(n, r"^[a-z_]+$")

    def test_barra_riel(self):
        shell = leer("shell.qml")
        self.assertIn('Ajustes.a.barraCara === "riel"', shell)
        self.assertIn("BarraRiel {", shell)
        riel = leer("modulos/barra/BarraRiel.qml")
        for s in ('BarraBase {', 'Paneles.alternar(m.button === Qt.RightButton ? "centro" : "lanzador")',
                  'Paneles.alternar("sesion")', "Hypr.irEscritorio", "exclusiveZone"):
            self.assertIn(s, riel)
        # el tope del 50 % de la barra y el marco solo con el cristal puesto (como dice el esquema): sin cristal, «Riel»
        # es una pieza opaca; antes bastaba con que Hyprland desenfocara para que todo saliera gris y translúcido
        for f in ("modulos/barra/BarraRiel.qml", "modulos/barra/Barra.qml", "modulos/barra/BarraLateral.qml", "modulos/marco/Marco.qml"):
            self.assertRegex(leer(f), r"Rendimiento\.vidrio && (ventana\.aj|Ajustes\.a)\.cristal \? Math\.min\(0\.5", f)
        self.assertIn('Ajustes.a.hoyCara === "pestanas" || ', leer("modulos/hoy/Hoy.qml"))
        self.assertIn("IconoM 1.0 IconoM.qml", leer("componentes/qmldir"))
        self.assertIn("Orejas 1.0 Orejas.qml", leer("componentes/qmldir"))

    def test_marco_sin_huecos_en_las_esquinas(self):
        """La barra puede empezar donde acaba la tira del marco: el marco pinta las dos puntas, en los cuatro lados."""
        m = leer("modulos/marco/Marco.qml")
        self.assertIn("model: raiz.pegada && !raiz.pintaBarra && !Ajustes.a.barraAutoOcultar ? 2 : 0", m)
        for t in ("index * (parent.width - width)", "index * (parent.height - height)", 'lado === "derecha" ? parent.width - width : 0', 'lado === "abajo" ? parent.height - height : 0'): self.assertIn(t, m)

    def test_menu_de_la_bandeja(self):
        # QsMenuAnchor no es un Item: «parent.modelData» dentro daba TypeError y el menú de la bandeja no abría
        for f in ("modulos/barra/BarraRiel.qml", "modulos/barra/BarraLateral.qml", "modulos/barra/Barra.qml"):
            t = leer(f)
            self.assertNotRegex(t, r"QsMenuAnchor \{[^}]*parent\.modelData", f)
            self.assertIn("menu: icoB.modelData.menu", t)

    def test_orejas(self):
        esq = leer("nucleo/Esquema.js")
        self.assertRegex(esq, r'k: "panelOrejas".*mostrarSi: \(a\) => a\.panelPegado')
        tar = leer("componentes/Tarjeta.qml")
        self.assertIn('pegada !== "" && Ajustes.a.panelOrejas', tar)
        self.assertIn("Orejas {", tar)
        ore = leer("componentes/Orejas.qml")
        for lado in ("arriba", "abajo", "izquierda", "derecha"): self.assertIn(f'"{lado}"', ore)

    def test_sesion_columna(self):
        esq = leer("nucleo/Esquema.js")
        ops = re.findall(r'\["([a-z]+)", "', re.search(r'k: "sesionCara".*?\]\](?:, av: true)? \}', esq, re.S).group(0))
        self.assertLessEqual({"columna", "fila", "rejilla"}, set(ops))
        ses = leer("modulos/sesion/Sesion_.qml")
        self.assertIn('Ajustes.a.sesionCara === "columna"', ses)
        self.assertIn("Mascota {", ses)
        self.assertIn("Qt.Key_Down", ses)

    def test_hoy_pestanas(self):
        hoy = leer("modulos/hoy/Hoy.qml")
        self.assertIn('Ajustes.a.hoyCara === "pestanas"', hoy)
        self.assertIn("HoyPestanas {", hoy)
        p = leer("modulos/hoy/HoyPestanas.qml")
        for s in ('"Panel"', '"Música"', '"Rendimiento"', "Calendario {", "Medidor {", "Sistema.medirDisco()"):
            self.assertIn(s, p)
        self.assertIn("function medirDisco()", leer("servicios/Sistema.qml"))

    def test_lanzador_cajon(self):
        esq = leer("nucleo/Esquema.js")
        ops = re.findall(r'\["([a-z]+)", "', re.search(r'k: "lanzadorCara".*?\]\](?:, av: true)? \}', esq, re.S).group(0))
        self.assertIn("cajon", ops)
        l = leer("modulos/lanzador/Lanzador.qml")
        self.assertIn('readonly property bool cajon: cara === "cajon"', l)
        self.assertIn("alto: soloBusqueda ? 86 : spot ? altoSpot : cajon ? 7 * 57", l)
        self.assertIn("Layout.row: panel.cajon ? 3 : 0", l)          # la búsqueda abajo
        self.assertIn("Layout.row: panel.cajon ? 0 : 3", l)          # la lista arriba
        self.assertIn("!panel.spot && !panel.cajon", l)              # sin rejilla

    def test_osd_columna(self):
        esq = leer("nucleo/Esquema.js")
        ops = re.findall(r'\["([a-z]+)", "', re.search(r'k: "osdCara".*?\]\](?:, av: true)? \}', esq, re.S).group(0))
        self.assertTrue({"columna", "pildora"} <= set(ops))
        o = leer("modulos/osd/Osd.qml")
        self.assertIn('Ajustes.a.osdCara === "columna"', o)
        self.assertIn('"" : ventana.pos; sombra: false', o)                  # pegado al borde, con orejas si las hay
        self.assertIn("visible: !ventana.columna", o)            # la píldora de siempre se esconde

    def test_look(self):
        d = node(r"""const vm = require("vm"), fs = require("fs"); const c = {}
            vm.runInNewContext(fs.readFileSync(process.argv[1], "utf8").replace(".pragma library", "") + ";this.L = lista; this.D = deLook", c)
            console.log(JSON.stringify({ l: c.L.find(l => l[0] === "ref-riel"), d: c.D }))""", SH / "nucleo/Looks.js")
        a = d["l"][4]
        self.assertEqual(a["barraCara"], "riel"); self.assertEqual(a["barraPosicion"], "izquierda")
        self.assertTrue(a["marcoPantalla"]); self.assertTrue(a["panelPegado"]); self.assertTrue(a["panelOrejas"])
        self.assertEqual((a["marcoGrosor"], a["marcoRadio"]), (10, 25))
        self.assertEqual(a["iconos"], "material"); self.assertEqual(a["fuente"], "Rubik")
        self.assertEqual(a["hoyCara"], "pestanas"); self.assertEqual(a["sesionCara"], "columna")
        self.assertEqual(a["lanzadorCara"], "cajon"); self.assertEqual(a["osdCara"], "columna")
        # al pasar a otro look, todo lo propio de este vuelve a su valor de serie
        for k in ("barraCara", "sesionCara", "panelOrejas", "iconos", "fuente", "hoyCara"): self.assertIn(k, d["d"])


if __name__ == "__main__":
    unittest.main()
