"""Música, letras, avisos, rápidos y calendarios se manejan sin ratón; y el mes del calendario siempre sale del reloj."""
import json, shutil, subprocess, unittest
from pathlib import Path

SH = Path(__file__).resolve().parents[3] / "shell"
leer = lambda r: (SH / r).read_text(encoding="utf-8")


def funcion(texto, nombre):
    i = texto.index(f"function {nombre}("); n = 0
    for j in range(texto.index("{", i), len(texto)):
        n += {"{": 1, "}": -1}.get(texto[j], 0)
        if n == 0: return texto[i:j + 1]


class Teclado(unittest.TestCase):
    @unittest.skipIf(shutil.which("node") is None, "sin node")
    def test_musica(self):
        guion = """const Qt = { Key_Right: 1, Key_Left: 2, Key_Space: 3, ShiftModifier: 4 }, h = [];
let actual = { length: 100, position: 98, canSeek: true, canTogglePlaying: true, canGoNext: true, canGoPrevious: false,
  togglePlaying() { h.push("pausa") }, next() { h.push("sig") }, previous() { h.push("ant") } };
""" + funcion(leer("servicios/Musica.qml"), "tecla") + """
const t = (key, modifiers = 0) => tecla({ key, modifiers });
const r = [t(3), t(1), t(2), t(1, 4)], fin = actual.position; actual.position = 2; t(2, 4); const ini = actual.position;
const otra = t(9); actual = null; console.log(JSON.stringify({ r, h, fin, ini, otra, nada: t(3) }))"""
        r = json.loads(subprocess.run(["node", "-e", guion], capture_output=True, text=True, check=True, timeout=20).stdout)
        self.assertEqual(r, {"r": [True] * 4, "h": ["pausa", "sig"], "fin": 99, "ini": 0, "otra": False, "nada": False})

    @unittest.skipIf(shutil.which("node") is None, "sin node")
    def test_rapidos(self):
        guion = """const Qt = { Key_Up: 1, Key_Down: 2, Key_Left: 3, Key_Right: 4, Key_M: 5 };
const audio = { volume: 0.98, muted: true }, Pipewire = { defaultAudioSink: { audio } };
const Pantalla = { hayBrillo: true, brillo: 0.5, fijarBrillo(v) { this.brillo = v } };
""" + funcion(leer("servicios/Sonido.qml"), "tecla") + """
const t = key => tecla({ key }), r = [];
t(1); r.push(audio.volume, audio.muted); audio.volume = 1.3; t(1); r.push(audio.volume); audio.volume = 0.02; t(2); r.push(audio.volume);
t(5); r.push(audio.muted); t(4); r.push(Pantalla.brillo); Pantalla.hayBrillo = false; r.push(t(3), t(9));
Pipewire.defaultAudioSink = null; r.push(t(1), t(5)); console.log(JSON.stringify(r))"""
        r = json.loads(subprocess.run(["node", "-e", guion], capture_output=True, text=True, check=True, timeout=20).stdout)
        self.assertEqual(r, [1, False, 1.3, 0, True, 0.55, False, False, False, False])

    def test_rapidos_en_todas_sus_formas(self):
        for f in ("Rapidos", "RapidosLateral", "RapidosTarjetas", "RapidosIsla"):
            t = leer(f"modulos/rapidos/{f}.qml")
            self.assertIn("caja.activeFocus && Sonido.tecla(k)", t, f); self.assertIn("onAbriendo: { caja.forceActiveFocus();", t, f)

    def test_calendarios(self):
        # al pasar de mes se perdía el enlace con el reloj y en enero el widget seguía en diciembre
        for f in ("componentes/Calendario.qml", "modulos/hoy/HoyDash.qml"):
            t = leer(f)
            self.assertIn("readonly property int mes: total % 12", t, f); self.assertIn("readonly property int anio: Math.floor(total / 12)", t, f)
            for k in ("PgUp", "PgDown", "Home"): self.assertIn(f'sequence: "{k}"', t, f)

    def test_los_dos_paneles(self):
        for f in ("modulos/musica/MusicaPanel.qml", "modulos/letras/LetrasPanel.qml"):
            self.assertIn("k.accepted = Musica.tecla(k)", leer(f)); self.assertIn("caja.forceActiveFocus()", leer(f))

    def test_avisos(self):
        t = leer("modulos/notificaciones/Centro.qml")
        for k in ("Down", "Up", "Return", "Delete", "L", "M", "1"): self.assertIn("Qt.Key_" + k, t)
        self.assertIn("onContentHeightChanged: Qt.callLater(verElegido)", t)


if __name__ == "__main__": unittest.main()
