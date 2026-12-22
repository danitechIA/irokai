"""Perfil «Grupos» (illogical-impulse, 06/12/2026): barra «grupos» arriba (40 px, grupos redondeados de
recursos+música, escritorios 1-10 y hora+utilidades; indicadores en una píldora), esquinas de la pantalla redondeadas,
ajustes rápidos en una barra lateral alta, aviso de volumen «etiqueta» bajo la barra y sesión en «rejilla» 4×2. Todo
con código propio; solo se miraron medidas y colores."""
import json, re, shutil, subprocess, unittest
from pathlib import Path
import sys
sys.path.insert(0, str(Path(__file__).resolve().parent))
from fuente_qml import leer as leer_qml  # noqa: E402

R = Path(__file__).resolve().parents[3]
SH = R / "shell"


def leer(f): return leer_qml(SH / f)


def node(js, *args):
    n = shutil.which("node")
    if not n: raise unittest.SkipTest("sin node")
    r = subprocess.run([n, "-e", js, *map(str, args)], capture_output=True, text=True, timeout=10)
    if r.returncode: raise AssertionError(r.stderr)
    return json.loads(r.stdout)


def esquema():
    return node(r"""const vm = require("vm"), fs = require("fs"); const c = {}
        vm.runInNewContext(fs.readFileSync(process.argv[1], "utf8").replace(".pragma library", "") + ";this.l = lista()", c)
        console.log(JSON.stringify(c.l.map(e => ({ k: e.k, def: e.def, ops: e.ops ? e.ops.map(o => o[0]) : null, min: e.min, max: e.max }))))""",
        SH / "nucleo/Esquema.js")


class EstiloGrupos(unittest.TestCase):
    def test_ajustes(self):
        e = {x["k"]: x for x in esquema()}
        self.assertIn("grupos", e["barraCara"]["ops"])
        self.assertIn("lateral", e["rapidosCara"]["ops"]); self.assertEqual(e["rapidosCara"]["def"], "panel")
        self.assertIn("etiqueta", e["osdCara"]["ops"]); self.assertEqual(e["osdCara"]["def"], "pildora")
        self.assertIn("rejilla", e["sesionCara"]["ops"]); self.assertEqual(e["sesionCara"]["def"], "fila")
        r = e["rinconesPantalla"]; self.assertEqual((r["def"], r["min"], r["max"]), (0, 0, 40))   # de serie, rectas

    def test_barra_grupos(self):
        t = leer("modulos/barra/BarraGrupos.qml"); sh = leer("shell.qml")
        # solo una barra a la vez: la de grupos sustituye a la normal (y a la segunda)
        self.assertIn('barraGrupos: !barraLateral && Ajustes.a.barraCara === "grupos"', sh)
        self.assertIn("model: barraLateral || barraPropia ? [] : pantallasBarra; Barra {}", sh); self.assertIn("barraPropia: barraGrupos || ", sh)
        self.assertIn("model: barraGrupos ? pantallasBarra : []; BarraGrupos {}", sh)
        self.assertIn("!barraLateral && !barraPropia ? pantallasBarra : []; Barra { segunda: true }", sh)
        self.assertRegex(t, r"(?m)^BarraBase \{")   # window, registration, audio: BarraBase.qml; self.assertIn("readonly property bool abajo", t)
        # grupos: 12 px de redondeo, 4 px de aire; 10 escritorios de 26 px; el activo en el primario
        self.assertRegex(t, r"anchors.topMargin: 4; anchors.bottomMargin: 4; radius: 12")
        self.assertIn("readonly property int celda: 26", t); self.assertIn("n: Hypr.cuantos(ventana.monitor, 10)", t); self.assertEqual(t.count("model: esc.n"), 2)
        self.assertIn("radius: width / 2; color: Paleta.acento", t)
        # recursos en anillos, hora • fecha en español, la píldora abre los ajustes rápidos
        for i in ("memory", "planner_review", "thermostat", "screenshot_region", "colorize"): self.assertIn(f'"{i}"', t)
        self.assertIn('Reloj.fechaBarra("dddd, dd/MM")', t)
        self.assertIn('Paneles.alternar(m.button === Qt.RightButton ? "notificaciones" : "rapidos")', t)
        # el menú de la bandeja se ancla al icono (QsMenuAnchor no tiene «parent»)
        self.assertIn("anchor.item: icoB", t)
        # en una Row/Column no se anclan hijos con fill (rompe la fila): la hora usa TapHandler
        self.assertNotRegex(t, r"Row \{[^{}]*\n[^{}]*Pulsable \{ anchors\.fill: parent; onClicked: Paneles\.alternar\(\"rapidos\"\) \}\n\s*\}\n\s*Item \{ width: 6")
        self.assertNotIn("usaSistema: false", t); self.assertNotIn("usaSistema: false", t)
        # IconoM.relleno es booleano (un 1 tumbó el arranque el 06/12/2026)
        for f in ("modulos/barra/BarraGrupos.qml", "modulos/rapidos/RapidosLateral.qml"):
            self.assertNotRegex(leer(f), r"relleno: (1|0)\b|\? 1 : 0")

    def test_rincones(self):
        t = leer("modulos/marco/Rincones.qml"); sh = leer("shell.qml")
        self.assertIn("Ajustes.a.rinconesPantalla > 0 && !Ajustes.a.marcoPantalla ? Quickshell.screens : []; Rincones {}", sh)
        self.assertIn('model: ["ai", "ad", "bi", "bd"]', t)       # cuatro ventanitas, no una a pantalla completa
        self.assertIn("implicitWidth: raiz.r; implicitHeight: raiz.r", t)
        self.assertIn("mask: Region {}", t)                         # no roban clics
        self.assertIn("WlrLayer.Overlay", t); self.assertIn("ExclusionMode.Ignore", t)

    def test_rapidos_lateral(self):
        t = leer("modulos/rapidos/RapidosLateral.qml"); sh = leer("shell.qml")
        self.assertIn('nombre: "rapidos"', t); self.assertIn('desde: "derecha"', t)
        self.assertIn("ancho: 460 - 10", t)
        self.assertIn("alto: height - franjaArriba - franjaAbajo - 10", t)
        self.assertIn('Ajustes.a.rapidosCara === "lateral" ? enfocada : []; RapidosLateral', sh)
        self.assertIn('Ajustes.a.rapidosCara === "lateral" ? enfocada : []; RapidosLateral', sh)
        for i in ("Notificaciones.lista", "Calendario", "Pantalla.fijarBrillo", "Red.pulsar()", "Bluetooth.alternar()", "implicitHeight: 350"):
            self.assertIn(i, t)
        self.assertIn("blockLoading: true", t)                      # el tiempo encendido no sale «0 min»
        self.assertNotIn("MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: panel.pestana", t)

    def test_osd_etiqueta(self):
        t = leer("modulos/osd/Osd.qml")
        self.assertIn('etiqueta: Ajustes.a.osdCara === "etiqueta"', t)
        self.assertIn("etiqueta ? 180 + 20", t)
        self.assertIn('etiqueta ? (Ajustes.a.barraPosicion === "arriba" ? Ajustes.a.barraAlto : 0)', t)   # bajo la barra
        self.assertIn('"󰃠": ["Brillo", "light_mode"]', t); self.assertIn('"󰕾": ["Volumen", "volume_up"]', t)
        self.assertIn("visible: !ventana.columna && !ventana.etiqueta", t)

    def test_sesion_rejilla(self):
        t = leer("modulos/sesion/Sesion_.qml")
        self.assertIn('rejilla: Ajustes.a.sesionCara === "rejilla"', t)
        self.assertIn("orden.length > 6 ? 4 : 3", t); self.assertIn("width: 120; height: 120", t)
        for n in ('"Hibernar"', '"Reiniciar a la BIOS"', '"Monitor del sistema"'): self.assertGreaterEqual(t.count(n), 1)   # (los círculos de «Cápsula» también traen Hibernar)
        self.assertIn("sel = Math.min(n - 1, sel + columnas)", t)                     # arriba/abajo saltan una fila
        self.assertIn("MouseArea { anchors.fill: parent; onClicked: Paneles.cerrar() }", t)
        self.assertIn('Sesion.reiniciarBios()', t); self.assertIn("import Quickshell\n", t)

    def test_look(self):
        d = node(r"""const vm = require("vm"), fs = require("fs"); const c = {}
            vm.runInNewContext(fs.readFileSync(process.argv[1], "utf8").replace(".pragma library", "") + ";this.L = lista; this.D = deLook", c)
            console.log(JSON.stringify({ l: c.L.find(l => l[0] === "ref-grupos"), d: c.D }))""", SH / "nucleo/Looks.js")
        a = d["l"][4]
        self.assertEqual((a["barraCara"], a["barraPosicion"], a["barraAlto"]), ("grupos", "arriba", 40))
        self.assertFalse(a["marcoPantalla"]); self.assertEqual(a["rinconesPantalla"], 23)
        self.assertEqual(a["rapidosCara"], "lateral"); self.assertEqual(a["sesionCara"], "rejilla")
        self.assertEqual((a["osdCara"], a["osdPosicion"]), ("etiqueta", "arriba"))
        self.assertEqual((a["notifPosicion"], a["notifAncho"]), ("arriba-centro", 410))
        self.assertEqual(a["iconos"], "material")
        for k in ("barraPosicion", "marcoPantalla", "panelFondo"): self.assertIn(k, a)
        for k in ("rinconesPantalla", "rapidosCara", "barraCara", "sesionCara", "osdCara"): self.assertIn(k, d["d"])


if __name__ == "__main__":
    unittest.main()
