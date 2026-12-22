"""Perfil «Pastillas» (06/12/2026): barra «pastillas» que flota a 4 px (48 px, cada pieza en su
pastilla: lanzador, escritorios en puntos con el activo alargado, música con barritas y controles, hora • día, tiempo,
bandeja, CPU, RAM, campana y estado), centro de control «tarjetas» (cabecera contigo, volumen y brillo lado a lado,
fichas de dos en dos con caja del primario), «Hoy» en tablero con pestañas (Resumen, Música, Tiempo, Ajustes) y OSD
«deslizador» abajo. Código propio; solo se miraron medidas y colores."""
import json, shutil, subprocess, unittest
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
        console.log(JSON.stringify(c.l.map(e => ({ k: e.k, def: e.def, ops: e.ops ? e.ops.map(o => o[0]) : null }))))""",
        SH / "nucleo/Esquema.js")


class EstiloPastillas(unittest.TestCase):
    def test_ajustes(self):
        e = {x["k"]: x for x in esquema()}
        self.assertIn("pastillas", e["barraCara"]["ops"]); self.assertEqual(e["barraCara"]["def"], "auto")
        self.assertIn("tarjetas", e["rapidosCara"]["ops"]); self.assertEqual(e["rapidosCara"]["def"], "panel")
        self.assertIn("dash", e["hoyCara"]["ops"]); self.assertEqual(e["hoyCara"]["def"], "completo")
        self.assertIn("deslizador", e["osdCara"]["ops"]); self.assertEqual(e["osdCara"]["def"], "pildora")

    def test_barra(self):
        t = leer("modulos/barra/BarraPastillas.qml"); sh = leer("shell.qml"); p = leer("componentes/Panel.qml")
        self.assertIn('barraPastillas: !barraLateral && Ajustes.a.barraCara === "pastillas"', sh)
        self.assertIn("Variants { model: barraPastillas ? pantallasBarra : []; BarraPastillas {} }", sh)
        self.assertIn("barraLateral || barraPropia ? [] : pantallasBarra; Barra {}", sh); self.assertIn("barraPropia: barraGrupos || barraPastillas", sh)
        self.assertIn('c === "pastillas" ? 4 :', p)           # los paneles dejan el hueco de la franja flotante
        self.assertIn("ocultar.sinSitio ? 0 : alto + hueco", t)
        self.assertIn("readonly property int hueco: 4", t)
        self.assertRegex(t, r"(?m)^BarraBase \{")   # window, registration, audio: BarraBase.qml; self.assertNotIn("usaSistema: false", t)
        self.assertIn("Visualizador.usuarios++", t); self.assertIn("Visualizador.usuarios--", t)   # las barritas solo miden si se ven
        for k in ("width: es ? esc.largo : esc.punto", 'Paneles.alternar("rapidos")', 'Paneles.abrir("lanzador", ":")',
                  "QsMenuAnchor { id: menuB", "Reloj.fechaBarra(\"ddd d\")", "Tiempo.icono(", "Notificaciones.lista.length > 0"):
            self.assertIn(k, t)
        self.assertNotIn('Paneles.alternar("portapapeles")', t)  # no existe ese panel

    def test_rapidos(self):
        t = leer("modulos/rapidos/RapidosTarjetas.qml"); sh = leer("shell.qml")
        self.assertIn('Ajustes.a.rapidosCara === "tarjetas" ? enfocada : []; RapidosTarjetas', sh)
        self.assertRegex(sh, r'\["lateral", "tarjetas"[^\]]*\]\.indexOf\(Ajustes\.a\.rapidosCara\) >= 0 \? \[\] : enfocada; Rapidos')
        self.assertIn('nombre: "rapidos"', t); self.assertIn("ancho: 560", t)
        self.assertIn("blockLoading: true", t)                   # si no, «encendido 0 minutos»
        self.assertIn("Sesion.bloquear()", t)
        self.assertEqual(t.count("Ficha {"), 7); self.assertEqual(t.count("Toque {"), 4)
        self.assertIn("columns: 2", t)

    def test_hoy(self):
        t = leer("modulos/hoy/HoyDash.qml"); h = leer("modulos/hoy/Hoy.qml")
        self.assertIn('readonly property bool dash: Ajustes.a.hoyCara === "dash"', h)
        self.assertIn("sourceComponent: HoyDash", h)
        self.assertIn("visible: !panel.revista && !panel.pestanas && !panel.dash", h)
        self.assertIn('[["dashboard", "Resumen"], ["music_note", "Música"], ["partly_cloudy_day", "Tiempo"], ["settings", "Ajustes"]]', t)
        self.assertIn("Layout.maximumWidth: 128", t)             # la columna de la hora no se estira
        self.assertIn("model: 42", t); self.assertIn("(primero.getDay() + 6) % 7", t)   # 6 semanas, empieza en lunes
        self.assertIn("Tiempo.dias.slice(0, 7)", t)

    def test_osd(self):
        t = leer("modulos/osd/Osd.qml")
        self.assertIn('readonly property bool deslizador: Ajustes.a.osdCara === "deslizador"', t)
        self.assertIn("visible: !ventana.columna && !ventana.etiqueta && !ventana.deslizador", t)
        self.assertIn("deslizador ? 264 + 20", t)

    def test_look(self):
        d = node(r"""const vm = require("vm"), fs = require("fs"); const c = {}
            vm.runInNewContext(fs.readFileSync(process.argv[1], "utf8").replace(".pragma library", "") + ";this.L = lista; this.D = deLook", c)
            console.log(JSON.stringify({ l: c.L.find(l => l[0] === "ref-pastillas"), d: c.D }))""", SH / "nucleo/Looks.js")
        a = d["l"][4]
        self.assertEqual((a["barraCara"], a["barraPosicion"], a["barraAlto"]), ("pastillas", "arriba", 48))
        self.assertEqual((a["rapidosCara"], a["hoyCara"], a["osdCara"], a["osdPosicion"]), ("tarjetas", "dash", "deslizador", "abajo"))
        self.assertEqual(a["iconos"], "material")
        for k in ("barraPosicion", "marcoPantalla", "panelFondo"): self.assertIn(k, a)
        for k in ("rapidosCara", "barraCara", "hoyCara", "osdCara"): self.assertIn(k, d["d"])


if __name__ == "__main__":
    unittest.main()
