"""Perfil «Tareas» (06/12/2026), al estilo de Windows 11: barra de tareas abajo a todo el ancho
(el tiempo a la izquierda; inicio, buscar, vista de tareas y apps en el centro; bandeja, red·volumen·batería y hora con
fecha a la derecha), menú de inicio (anclado, recomendado, tú y apagar), centro de actividades junto a la hora y
widgets a la izquierda. Código propio; solo se miraron medidas y colores."""
import json, shutil, subprocess, unittest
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


def esquema():
    return node(r"""const vm = require("vm"), fs = require("fs"); const c = {}
        vm.runInNewContext(fs.readFileSync(process.argv[1], "utf8").replace(".pragma library", "") + ";this.l = lista()", c)
        console.log(JSON.stringify(c.l.map(e => ({ k: e.k, def: e.def, ops: e.ops ? e.ops.map(o => o[0]) : null }))))""",
        SH / "nucleo/Esquema.js")


def look(i):
    return node(r"""const vm = require("vm"), fs = require("fs"); const c = {}
        vm.runInNewContext(fs.readFileSync(process.argv[1], "utf8").replace(".pragma library", "") + ";this.l = buscar(process_id)", Object.assign(c, { process_id: process.argv[2] }))
        console.log(JSON.stringify(c.l))""", SH / "nucleo/Looks.js", i)


class EstiloTareas(unittest.TestCase):
    def test_ajustes(self):
        e = {x["k"]: x for x in esquema()}
        self.assertIn("tareas", e["barraCara"]["ops"])
        self.assertIn("inicio", e["lanzadorCara"]["ops"])

    def test_barra(self):
        t = leer("modulos/barra/BarraTareas.qml"); sh = leer("shell.qml")
        self.assertIn('barraTareas: !barraLateral && Ajustes.a.barraCara === "tareas"', sh)
        self.assertIn("Variants { model: barraTareas ? pantallasBarra : []; BarraTareas {} }", sh)
        self.assertIn("|| barraTareas", sh)
        # sin «abajo», Panel.franjaAbajo no la veía y los paneles (widgets) tapaban la barra
        self.assertIn("readonly property bool abajo: !arriba", t)
        for k in ('Paneles.alternar(b === Qt.RightButton ? "sesion" : "lanzador")', 'Paneles.alternar("vista")', "model: ScriptModel { values: Dock.ids }",
                  "Dock.pulsar(app.entrada)", "SystemTray.items", 'Paneles.alternar("rapidos")', '"notificaciones"', 'Paneles.alternar("hoy")'):
            self.assertIn(k, t)

    def test_inicio(self):
        t = leer("modulos/lanzador/Lanzador.qml")
        self.assertIn('readonly property bool inicio: cara === "inicio"', t)
        self.assertIn('inicio ? (Ajustes.a.barraPosicion === "arriba" ? "arriba" : "abajo")', t)
        for k in ('"Anclado"', '"Recomendado"', '"Todas las apps  ›"', 'Paneles.abrir("sesion")', "Dock.fijadas", "visible: panel.vistaInicio"):
            self.assertIn(k, t)

    def test_rapidos_junto_a_la_barra(self):
        # regresión: «alineacion: 1» se quedó dentro de un comentario y el panel salía centrado
        t = leer("modulos/rapidos/Rapidos.qml")
        self.assertRegex(t, r"\n\s+alineacion: 1\n")

    def test_look(self):
        l = look("ref-tareas")
        self.assertEqual(l[1], "Tareas")
        a = l[4]
        for k, v in {"barraCara": "tareas", "barraPosicion": "abajo", "barraAlto": 48, "lanzadorCara": "inicio", "rapidosCara": "panel",
                     "hoyCara": "lateral", "notifPosicion": "abajo-derecha", "dockVisible": False, "marcoPantalla": False}.items():
            self.assertEqual(a[k], v, k)


if __name__ == "__main__":
    unittest.main()
