"""Perfil «Burbujas» (06/12/2026): barra «burbujas» (sin franja: cada grupo es una burbuja suelta del
fondo con pastillas teñidas del primario dentro: sello, música con carátula redonda y artista/título en dos líneas,
escritorios, apps en el centro, utilidades, tiempo, «día, dd/mm» + la hora en una pastilla del primario, volumen y red
en una burbuja entera del primario y el botón de la barra lateral), «Hoy» lateral a la izquierda (hora, tiempo,
semana, música, interruptores y cuatro anillos), ajustes rápidos «lateral» a la derecha y dock abajo. Código propio;
solo se miraron medidas y colores."""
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


class EstiloBurbujas(unittest.TestCase):
    def test_ajustes(self):
        e = {x["k"]: x for x in esquema()}
        self.assertIn("burbujas", e["barraCara"]["ops"]); self.assertEqual(e["barraCara"]["def"], "auto")
        self.assertIn("lateral", e["hoyCara"]["ops"]); self.assertEqual(e["hoyCara"]["def"], "completo")

    def test_barra(self):
        t = leer("modulos/barra/BarraBurbujas.qml"); sh = leer("shell.qml"); p = leer("componentes/Panel.qml")
        self.assertIn('barraBurbujas: !barraLateral && Ajustes.a.barraCara === "burbujas"', sh)
        self.assertIn("Variants { model: barraBurbujas ? pantallasBarra : []; BarraBurbujas {} }", sh)
        self.assertIn("barraPropia: barraGrupos || barraPastillas || barraBurbujas", sh)   # ni la barra de siempre ni la segunda
        self.assertIn('c === "burbujas" ? 5', p)
        self.assertIn('ocultar.sinSitio ? 0 : alto + hueco', t)
        self.assertRegex(t, r"(?m)^BarraBase \{")   # window, registration, audio: BarraBase.qml; self.assertNotIn("usaSistema: false", t)
        for k in ("model: ScriptModel { values: Dock.ids }", "Dock.pulsar(app.entrada)", "Captura.editar()", "Pantalla.fijarBrillo(", "Tiempo.icono(",
                  'Reloj.fechaBarra("ddd, dd/MM")', "llena: true", 'Paneles.alternar(b === Qt.RightButton ? "notificaciones" : "rapidos")',
                  "running: !!ventana.reproductor && ventana.reproductor.isPlaying && Rendimiento.efectos", "QsMenuAnchor { id: menuB"):
            self.assertIn(k, t)
        self.assertNotIn("parent.parent.parent.hay", t)          # (las cadenas de parent se rompían al mover piezas)

    def test_hoy(self):
        t = leer("modulos/hoy/HoyLateral.qml"); sh = leer("shell.qml")
        self.assertIn('Ajustes.a.hoyCara === "lateral" ? [] : enfocada; Hoy {', sh)
        self.assertIn('Ajustes.a.hoyCara === "lateral" ? enfocada : []; HoyLateral', sh)
        self.assertIn('Cargador { nombre: "hoy"; Scope {', sh)  # el cargador admite un solo componente
        self.assertIn('nombre: "hoy"', t); self.assertIn("ancho: 430 - 10", t)
        self.assertIn("onAbiertoChanged: pedir(abierto)", t); self.assertIn("Component.onDestruction: pedir(false)", t)
        self.assertIn("Layout.preferredWidth: 1; spacing: 3", t)   # la semana en columnas iguales
        self.assertEqual(t.count("Anillo { anchors.centerIn"), 1); self.assertIn('["thermostat", Math.min(1, Sistema.temperatura / 100)', t)
        for k in ("Widgets_.editando = true", "Tiempo.actualizar()", "Sesion.bloquear()", "Pantalla.alternarLuz()", 'Paneles.abrir("fondos")'):
            self.assertIn(k, t)

    def test_look(self):
        l = look("ref-burbujas")
        self.assertEqual(l[1], "Burbujas")
        a = l[4]
        for k, v in {"barraCara": "burbujas", "hoyCara": "lateral", "rapidosCara": "lateral", "dockVisible": True, "iconos": "material",
                     "barraPosicion": "arriba", "marcoPantalla": False, "panelFondo": "panel"}.items():
            self.assertEqual(a[k], v, k)


if __name__ == "__main__":
    unittest.main()
