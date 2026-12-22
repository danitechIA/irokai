"""Perfil «Anillos» (06/12/2026): barra «línea» fina
y translúcida (sello y app, cifras en anillitos, la canción con mini visualizador, «HH:mm • ddd, dd/MM» en el centro,
utilidades, batería en pastilla, el tiempo y al final BT, avisos, no molestar, red y apagar), panel «clima» (calendario,
siete lunas, horas en elipse alrededor de la hora, arco del sol y cuatro medidores), Hoy «revista», música en órbita y
un escritorio de ejemplo con poema, fecha, letra y barras. Código propio; solo se miraron medidas."""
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


class EstiloAnillos(unittest.TestCase):
    def test_ajustes(self):
        e = {x["k"]: x for x in esquema()}
        self.assertIn("linea", e["barraCara"]["ops"])

    def test_barra(self):
        t = leer("modulos/barra/BarraLinea.qml"); sh = leer("shell.qml")
        self.assertIn('barraLinea: !barraLateral && Ajustes.a.barraCara === "linea"', sh)
        self.assertIn("Variants { model: barraLinea ? pantallasBarra : []; BarraLinea {} }", sh)
        self.assertIn("|| barraLinea", sh)
        self.assertIn("readonly property bool abajo:", t)          # para Panel.franjaAbajo
        # el visualizador solo se pide mientras suena algo, y se devuelve al destruir la barra
        self.assertIn("onPideBarrasChanged: { Visualizador.usuarios += pideBarras ? 1 : -1", t)
        self.assertIn("if (ventana.pideBarras) Visualizador.usuarios--", t)
        self.assertNotIn("parent.parent", t)
        for k in ('Paneles.alternar(m.button === Qt.RightButton ? "notificaciones" : "clima")', 'destino: "sistema"',
                  "Captura.editar()", 'Irokai.ejecutar(["grabar"])', 'Irokai.ejecutar(["color"])', "Pantalla.alternarLuz()",
                  "Ajustes.a.noMolestar = !Ajustes.a.noMolestar", 'Paneles.alternar("sesion")', "Bluetooth.alternar()"):
            self.assertIn(k, t)

    def test_clima(self):
        t = leer("modulos/hoy/Clima.qml"); sh = leer("shell.qml")
        self.assertIn('Cargador { nombre: "clima"; Variants { model: enfocada; Clima {', sh)
        self.assertIn('nombre: "clima"', t); self.assertIn("Calendario {", t)
        self.assertIn("Layout.maximumWidth: 250", t)              # el calendario aplastaba el tiempo
        self.assertIn("onFChanged: lienzo.requestPaint()", leer("componentes/LunaFase.qml"))     # las lunas se pintaban antes de saber su fase
        for k in ("Tiempo.proximas(7)", '"Viento"', '"Humedad"', '"Lluvia"', '"Sensación"', "panel.hoy.sale", "panel.hoy.pone"):
            self.assertIn(k, t)
        self.assertNotIn("parent.parent", t)

    def test_fase_luna(self):
        # la misma cuenta que Clima.fase: luna llena el 24/11/2026 (como en la captura de «Anillos») y nueva el 9/12/2026
        import datetime
        def fase(y, m, d):
            t = datetime.datetime(y, m, d, 21, tzinfo=datetime.timezone.utc) - datetime.datetime(2000, 1, 6, 18, 14, tzinfo=datetime.timezone.utc)
            p = t.total_seconds() / 86400 / 29.530588853
            return p - int(p)
        self.assertLess(abs(fase(2026, 11, 24) - 0.5), 0.05)
        self.assertLess(min(fase(2026, 12, 9), 1 - fase(2026, 12, 9)), 0.05)
        self.assertIn("29.530588853", leer("nucleo/Luna.js"))
        for p in ("modulos/hoy/Clima.qml", "componentes/Atmosfera.qml"):      # una sola cuenta: «Hoy» y el tiempo no se contradicen
            self.assertIn("Luna.js", leer(p)); self.assertNotIn("29.530588853", leer(p))

    def test_look_y_ejemplo(self):
        l = look("ref-anillos")
        self.assertEqual(l[1], "Anillos")
        a = l[4]
        for k, v in {"barraCara": "linea", "barraPosicion": "arriba", "hoyCara": "revista", "musicaCara": "orbita",
                     "sistemaCara": "medidores", "panelEstrellas": True, "panelFondo": "panel", "dockVisible": False}.items():
            self.assertEqual(a[k], v, k)
        ej = leer("nucleo/Ejemplos.js")
        self.assertIn('["ref-anillos", "Anillos"', ej)
        for w in ('tipo: "poema"', 'tipo: "fecha"', 'tipo: "letra"', 'tipo: "orbita"'):
            self.assertIn(w, ej[ej.index('["ref-anillos"'):ej.index('// ───────────── Games')])


if __name__ == "__main__":
    unittest.main()
