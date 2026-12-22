"""Sonido: qué es cada nodo de PipeWire (22/12/2026). La lista de volumen por app salía siempre vacía (Quickshell da
isSink = true a las apps que suenan), los micrófonos que no eran el predeterminado no salían, y quien graba el sonido del
escritorio contaba como «usa el micrófono». Y las barras con dibujo propio no avisaban ni de eso ni de una ventana que reclama."""
import json, re, subprocess, unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3]
SONIDO = (R / "shell/servicios/Sonido.js").read_text(encoding="utf-8").replace(".pragma library", "")


def nodo(clase, stream=True, sink=False, audio=True, **p):
    return {"isStream": stream, "isSink": sink, "audio": {} if audio else None, "name": p.pop("name", "x"),
            "properties": {"media.class": clase, **p} if clase else {}}


def js(expr, nodos):
    r = subprocess.run(["node", "-e", f"{SONIDO}\nconst l={json.dumps(nodos)};console.log(JSON.stringify({expr}))"], capture_output=True, text=True, check=True)
    return json.loads(r.stdout)


class Nodos(unittest.TestCase):
    def test_apps_que_suenan(self):
        l = [nodo("Stream/Output/Audio", sink=True, **{"application.name": "Firefox"}), nodo("Stream/Input/Audio", **{"application.name": "Llamada"}),
             nodo("Audio/Sink", stream=False, sink=True)]
        self.assertEqual(js("l.filter(suena).map(nombre)", l), ["Firefox"])

    def test_microfonos_sin_seguir(self):      # sin PwObjectTracker, properties llega vacío
        l = [nodo("", stream=False), nodo("", stream=False, sink=True), nodo("", stream=False, audio=False)]
        self.assertEqual(js("l.map(n => [esMicro(n), esSalida(n)])", l), [[True, False], [False, True], [False, False]])

    def test_quien_escucha(self):
        n = "application.name"
        l = [nodo("Stream/Input/Audio", **{n: "Llamada"}), nodo("Stream/Input/Audio", **{n: "Llamada"}), nodo("Stream/Input/Audio", name="cava"),
             nodo("Stream/Input/Audio", **{n: "OBS", "stream.capture.sink": "true"}), nodo("Stream/Input/Audio", **{n: "Volumen", "stream.monitor": "true"})]
        self.assertEqual(js("nombres(l.filter(escucha))", l), ["Llamada"])


class Barras(unittest.TestCase):
    def test_todas_avisan(self):
        base = (R / "shell/modulos/barra/BarraBase.qml").read_text(encoding="utf-8")
        self.assertIn("PuntoPrivado", base)
        for f in sorted((R / "shell/modulos/barra").glob("Barra*.qml")):
            t = f.read_text(encoding="utf-8")
            if re.search(r"^BarraBase \{", t, re.M) and "Hypr.irEscritorio(" in t and "Escritorios {" not in t:
                self.assertRegex(t, r"ventana\.reclama", f.name)

    def test_nadie_mira_los_nodos_por_su_cuenta(self):
        for f in (R / "shell").rglob("*.qml"):
            if f.name != "Sonido.qml":
                self.assertNotIn("media.class", f.read_text(encoding="utf-8"), f.name)


if __name__ == "__main__":
    unittest.main()
