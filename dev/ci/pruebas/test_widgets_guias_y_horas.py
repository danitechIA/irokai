"""Widgets y horas (22/12/2026): guías al arrastrar (Zonas.guiar), un clic que no mueve ni fija el widget, la hora de 12 h
de los relojes grandes (Qt solo la da si el formato lleva «ap»: salía 15:04) y «hoy» del tiempo buscado por fecha."""
import json, re, shutil, subprocess, unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3]
SH = R / "shell"
JS = r"""
const vm = require("vm"), fs = require("fs"); const c = {}
vm.runInNewContext(fs.readFileSync(process.argv[1], "utf8").replace(".pragma library", "") + ";this.guiar = guiar", c)
const m = { izq: 48, der: 48, arriba: 60, abajo: 48 }, g = (x, y, o) => c.guiar({ x, y, w: 200, h: 100 }, o || [], 1920, 1080, m, 7)
console.log(JSON.stringify({ centro: g(864, 487), margen: g(44, 65), derecha: g(1675, 300), lejos: g(500, 300), otro: g(303, 700, [{ x: 300, y: 200, w: 400, h: 90 }]) }))
"""


def funcion(texto, nombre):
    """cuerpo JS de una función QML «function nombre(args)[: tipo] { … }», para pasarla por node"""
    m = re.search(r"function %s\((.*?)\)(?:: \w+)? \{" % nombre, texto); n, i = 1, m.end()
    while n: n += {"{": 1, "}": -1}.get(texto[i], 0); i += 1
    return "function %s(%s) {%s" % (nombre, m.group(1), texto[m.end():i])


def node(codigo, *args):
    r = subprocess.run(["node", "-e", codigo, *args], capture_output=True, text=True, timeout=20)
    assert r.returncode == 0, r.stderr
    return json.loads(r.stdout)


@unittest.skipUnless(shutil.which("node"), "sin node")
class ConNode(unittest.TestCase):
    def test_guias(self):
        r = node(JS, str(SH / "modulos/widgets/Zonas.js"))
        self.assertEqual(r["centro"], {"x": 860, "y": 490, "gx": 960, "gy": 540})
        self.assertEqual(r["margen"], {"x": 48, "y": 60, "gx": 48, "gy": 60})
        self.assertEqual((r["derecha"]["x"], r["derecha"]["gy"]), (1672, -1))
        self.assertEqual(r["lejos"], {"x": 500, "y": 300, "gx": -1, "gy": -1})
        self.assertEqual((r["otro"]["x"], r["otro"]["gx"]), (300, 300))      # alineado con el borde del otro

    def test_hora_12(self):
        t = (SH / "servicios/Reloj.qml").read_text()
        r = node("const Ajustes = { a: { reloj24: false } }; " + funcion(t, "horasDe")
                 + "; const h = x => horasDe(new Date(2026, 0, 1, x)); const s = [h(0), h(9), h(12), h(15)]; Ajustes.a.reloj24 = true; console.log(JSON.stringify(s.concat([h(9), h(15)])))")
        self.assertEqual(r, ["12", "9", "12", "3", "09", "15"])

    def test_bateria_sin_60_minutos(self):
        t = (SH / "modulos/widgets/BateriaW.qml").read_text()
        i = (SH / "nucleo/Idioma.qml").read_text()
        r = node("const Idioma = { duracion: " + funcion(i, "duracion") + " }; " + funcion(t, "tiempo") + "; console.log(JSON.stringify([tiempo(7190), tiempo(20), tiempo(5400), tiempo(0)]))")
        self.assertEqual(r, ["2 h", "1 min", "1 h 30 min", ""])


class EnElCodigo(unittest.TestCase):
    def todo(self): return [(p, p.read_text()) for p in SH.rglob("*.qml")]

    def test_ningun_formato_de_12h_sin_ap(self):
        for p, t in self.todo():
            for f in re.findall(r'formatDateTime\([^;\n]*?"((?:h|hh)(?::mm)?(?::ss)?)"', t): self.fail(f"{p.name}: «{f}» sin «ap» sale en 24 h (usa Reloj.corta/horasDe)")

    def test_hoy_por_fecha(self):
        for p, t in self.todo():
            if p.name != "Tiempo.qml": self.assertNotRegex(t, r"(datos|\bt)\.dias(\[0\]|\.slice)", p.name)

    def test_un_comentario_no_se_come_codigo(self):
        for p, t in self.todo():
            for l in t.splitlines(): self.assertNotRegex(l, r'\s// \([^"]*\); (fillMode|asynchronous|visible|width|height|color|text): ', p.name)

    def test_un_clic_no_mueve(self):
        self.assertIn("if (movido) Widgets_.mover(", (SH / "modulos/widgets/Widgets.qml").read_text())


if __name__ == "__main__": unittest.main()
