"""«Luego» en un aviso: se guarda, sale de la lista y vuelve a su hora (con el texto como dato, nunca como opción de notify-send)."""
import json, re, shutil, subprocess, unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3]
QML = (R / "shell/servicios/Notificaciones.qml").read_text(encoding="utf-8")


def funcion(nombre):
    i = QML.index(f"function {nombre}("); n = 0
    for j in range(QML.index("{", i), len(QML)):
        n += {"{": 1, "}": -1}.get(QML[j], 0)
        if n == 0: return QML[i:j + 1]


@unittest.skipIf(shutil.which("node") is None, "sin node")
class Luego(unittest.TestCase):
    def pasar(self, cola):
        guion = """let pospuestos = [], lista = [], quitados = [], lanzados = [], guardado = "";
const raiz = {}, ficheroPos = { setText: t => guardado = t }, Quickshell = { execDetached: a => lanzados.push(a) };
function quitar(id) { quitados.push(id); lista = lista.filter(x => x.id !== id) }
""" + "\n".join(funcion(f) for f in ("ponerPospuestos", "posponer", "devolver")) + "\n" + cola
        r = subprocess.run(["node", "-e", guion], capture_output=True, text=True, timeout=20)
        self.assertEqual(r.returncode, 0, r.stderr)
        return json.loads(r.stdout)

    def test_va_y_vuelve(self):
        r = self.pasar("""lista = [{ id: "7-1", app: "Correo", icono: "image:x", titulo: "--raro", cuerpo: "-h hola" }];
posponer({ id: 7, dismiss() {} }, true, 60000); const espera = JSON.parse(guardado).length;
devolver(x => x.fin <= Date.now()); const pronto = lanzados.length; devolver(() => true);
console.log(JSON.stringify({ espera, pronto, quitados, l: lanzados[0], quedan: pospuestos.length }))""")
        self.assertEqual((r["espera"], r["pronto"], r["quitados"], r["quedan"]), (1, 0, ["7-1"], 0))
        self.assertEqual(r["l"][-3:], ["--", "--raro", "-h hola"])
        self.assertNotIn("-i", r["l"])      # la imagen de una app ya no existe al volver

    def test_el_mas_proximo_primero(self):
        r = self.pasar("""posponer({ id: "a", app: "A", titulo: "a" }, false, 9000); posponer({ id: "b", app: "B", titulo: "b" }, false, 5000);
posponer({ id: "c", app: "C" }, false, NaN); console.log(JSON.stringify(pospuestos.map(x => x.app)))""")
        self.assertEqual(r, ["B", "A"])


class NoMolestar(unittest.TestCase):
    def test_espera(self): self.assertRegex(QML, r"running: raiz\.pospuestos\.length > 0 && !raiz\.silencioFirme")


class Hora(unittest.TestCase):
    def test_sigue_contando(self):      # con el panel abierto un aviso decía «ahora» para siempre
        self.assertIn("const _ = Reloj.fecha", re.search(r"function haceCuanto.*", (R / "shell/modulos/notificaciones/Aviso.qml").read_text(encoding="utf-8")).group(0))


if __name__ == "__main__": unittest.main()
