"""Perfil «Muesca» (06/12/2026): marco negro de 8 px con una muesca colgando arriba en el centro
(«Dom 6» con el número en el primario y la hora), unida al marco con dos curvas; círculos sueltos a sus lados (carátula
o sello, red) y otro arriba a la derecha (ajustes rápidos); el centro de control «isla» sale de la muesca pegado al marco,
con pestañas de iconos (control, música, calendario, tiempo); y el dock pegado abajo. Código propio; solo
se miran medidas y colores."""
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


class EstiloMuesca(unittest.TestCase):
    def test_ajustes(self):
        e = {x["k"]: x for x in esquema()}
        self.assertIn("muesca", e["barraCara"]["ops"])
        self.assertIn("isla", e["rapidosCara"]["ops"]); self.assertEqual(e["rapidosCara"]["def"], "panel")
        self.assertIn("dockPegado", e); self.assertEqual(e["dockPegado"]["def"], False)
        self.assertRegex(leer("nucleo/Looks.js"), r'"dockPegado"[^\]]*\]')   # en deLook: los demás looks lo devuelven a su valor

    def test_barra(self):
        t = leer("modulos/barra/BarraMuesca.qml"); sh = leer("shell.qml")
        self.assertIn('barraMuesca: !barraLateral && Ajustes.a.barraCara === "muesca"', sh)
        self.assertIn("Variants { model: barraMuesca ? pantallasBarra : []; BarraMuesca {} }", sh)
        self.assertIn("|| barraMuesca", sh)
        self.assertIn("mask: Region { item: ocultar.escondida ? ocultar.franja : muesca;", t)       # fuera de la muesca y los círculos, el ratón pasa
        self.assertIn('Orejas { lado: "arriba"', t)
        self.assertIn("color: cAjustes.marcado", t)              # (parent era el Item de dentro, no el círculo)
        for k in ('Paneles.alternar(m.button === Qt.RightButton ? "notificaciones"', 'Paneles.abrir("rapidos", "wifi")', "Reloj.fecha.getDate()"):
            self.assertIn(k, t)

    def test_marco_y_panel(self):
        m = leer("modulos/marco/Marco.qml"); p = leer("componentes/Panel.qml")
        self.assertIn('readonly property bool muesca: cara === "muesca"', m)
        self.assertIn('lado === l && !raiz.muesca ?', m)        # arriba el marco sigue fino
        self.assertIn('&& !muesca', m)
        self.assertIn('!(c === "muesca" && Ajustes.a.marcoPantalla && Ajustes.a.panelPegado)', p)   # la isla sale del marco

    def test_isla(self):
        t = leer("modulos/rapidos/RapidosIsla.qml"); sh = leer("shell.qml")
        self.assertIn('Ajustes.a.rapidosCara === "isla" ? enfocada : []; RapidosIsla', sh)
        self.assertIn('["lateral", "tarjetas", "isla"].indexOf(Ajustes.a.rapidosCara) >= 0 ? [] : enfocada; Rapidos', sh)
        self.assertIn('nombre: "rapidos"', t); self.assertIn("ancho: 460", t); self.assertIn("Tarjeta { anchors.fill: parent }", t)
        self.assertIn("onPideBarrasChanged: Visualizador.usuarios += pideBarras ? 1 : -1", t)
        self.assertIn("Component.onDestruction: if (pideBarras) Visualizador.usuarios--", t)
        self.assertNotIn("parent.parent.parent", t)
        for k in ('["control", "tune"]', '["musica", "music_note"]', '["calendario", "calendar_month"]', '["tiempo", "cloud"]',
                  "Calendario {", 'Irokai.ejecutar(["grabar"])', "Sesion.bloquear()", "Bluetooth.alternar()", "Red.pulsar()"):
            self.assertIn(k, t)

    def test_dock(self):
        d = leer("modulos/dock/Dock.qml")
        self.assertIn('readonly property bool pegado: Ajustes.a.dockPegado && lado === "abajo"', d)
        self.assertIn('Orejas { lado: "abajo"', d)
        self.assertIn("Rendimiento.efectos && !ventana.pegado ?", d)   # sin lupa: los iconos no se salen del dock
        self.assertIn('cara: pegado || !Ajustes.a.dockFondo ? ""', d)      # pegado: sin placa propia (la dibujan las orejas)

    def test_look(self):
        l = look("ref-muesca")
        self.assertEqual(l[1], "Muesca")
        a = l[4]
        for k, v in {"barraCara": "muesca", "rapidosCara": "isla", "marcoPantalla": True, "panelPegado": True, "panelOrejas": True,
                     "dockVisible": True, "dockPegado": True, "barraPosicion": "arriba", "panelFondo": "panel", "iconos": "material"}.items():
            self.assertEqual(a[k], v, k)


if __name__ == "__main__":
    unittest.main()
