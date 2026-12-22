"""Buscador del selector de fondos, Ctrl+Z al editar widgets y tema claro/oscuro según el sol (22/12/2026)."""
import json, re, shutil, subprocess, unittest
from pathlib import Path

SH = Path(__file__).resolve().parents[3] / "shell"
SEL = (SH / "modulos/fondos/Selector.qml").read_text(encoding="utf-8")
WID = (SH / "servicios/Widgets_.qml").read_text(encoding="utf-8")
PAN = (SH / "servicios/Pantalla.qml").read_text(encoding="utf-8")


def bloque(texto, inicio):
    i = texto.index(inicio); a = texto.index("{", i); n = 0
    for j in range(a, len(texto)):
        n += {"{": 1, "}": -1}.get(texto[j], 0)
        if n == 0: return texto[a:j + 1]
    raise AssertionError(inicio)


def node(js):
    r = subprocess.run(["node", "-e", js], capture_output=True, text=True, timeout=20)
    assert r.returncode == 0, r.stderr
    return json.loads(r.stdout)


@unittest.skipUnless(shutil.which("node"), "hace falta node")
class Logica(unittest.TestCase):
    def test_deshacer_vuelve_paso_a_paso(self):
        cuerpo = "\n".join("function " + f + bloque(WID, "function " + f) for f in ("deshacer()", "guardar(l)", "quitar(i)", "olvidar(w)"))
        self.assertEqual(node("""
            const A = { a: { widgets: [1, 2, 3], widgetsNinguno: false }, guardar() {} }; const Ajustes = A
            let pasos = [], editando = true, elegido = -1; function fijar() {}
            Object.defineProperty(globalThis, "lista", { get: () => A.a.widgets })
            """ + cuerpo + """
            const r = []; quitar(0); r.push(A.a.widgets); quitar(0); quitar(0); r.push([A.a.widgets, A.a.widgetsNinguno])
            deshacer(); r.push([A.a.widgets, A.a.widgetsNinguno]); deshacer(); deshacer(); deshacer(); r.push(A.a.widgets)
            console.log(JSON.stringify(r))"""), [[2, 3], [[], True], [[3], False], [1, 2, 3]])

    def test_de_noche(self):
        f = "function noche(aj, hh, dd) { const Ajustes = { a: aj }, Reloj = { fecha: new Date(2026, 5, 10, hh, 0) }, Tiempo = { hay: !!dd, datos: { dias: dd } }; " \
            + bloque(PAN, "readonly property bool deNoche:")[1:-1] + "}"
        a = "{ luzDesde: 21, luzHasta: 7 }"; sol = "[{ fecha: '2026-06-10', sale: '06:15', pone: '21:30' }]"
        self.assertEqual(node(f"{f} console.log(JSON.stringify([noche({a}, 21, {sol}), noche({a}, 22, {sol}), noche({a}, 5, {sol}), noche({a}, 12, {sol}),"
                              f" noche({a}, 21), noche({a}, 12), noche({{ luzDesde: 1, luzHasta: 6 }}, 23), noche({{ luzDesde: 5, luzHasta: 5 }}, 12)]))"),
                         [False, True, True, False, True, False, False, False])

    def test_buscar_sin_acentos_y_por_palabras(self):
        llano = "function llano(s) " + bloque(SEL, "function llano(s)")
        cond = re.search(r"&& \(!palabras\.length \|\| (palabras\.every\(.*\))\)\)", SEL).group(1)
        self.assertEqual(node(llano + """
            const f = { n: "montaña-niebla", c: "calma", k: "verde", v: true }
            const va = (b) => { const palabras = llano(b).split(/\\s+/).filter(p => p); return !palabras.length || """ + cond + """ }
            console.log(JSON.stringify(["montana", "VERDE niebla", "animado", "rojo", " "].map(va)))"""), [True, True, True, False, True])


class Sitio(unittest.TestCase):
    def test_anillo_del_color_elegido(self):      # compared with the window's own colour: it never showed
        self.assertNotIn("panel.color === modelData[0]", SEL)

    def test_tecla_y_orden(self):
        self.assertIn("Qt.Key_Z && (k.modifiers & Qt.ControlModifier)", (SH / "modulos/widgets/Widgets.qml").read_text(encoding="utf-8"))
        self.assertIn('k.text === "/"', SEL)


if __name__ == "__main__":
    unittest.main()
