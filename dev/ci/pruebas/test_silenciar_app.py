"""Silenciar una app desde el centro de avisos (22/12/2026)."""
import json, shutil, subprocess, unittest
from pathlib import Path

SH = Path(__file__).resolve().parents[3] / "shell"
NOT = (SH / "servicios/Notificaciones.qml").read_text(encoding="utf-8")
CEN = (SH / "modulos/notificaciones/Centro.qml").read_text(encoding="utf-8")


def trozo(de, hasta):
    return NOT[NOT.index(de):NOT.index(hasta)]


class Silenciar(unittest.TestCase):
    @unittest.skipUnless(shutil.which("node"), "hace falta node")
    def test_callar_y_volver(self):
        fs = trozo("    function callada(app)", "    // apps to offer in the Centre") .replace("readonly property var reglas:", "const reglas =")
        js = ("const Ajustes = { a: { avisosCallados: [], avisosSiempre: [], avisosNunca: [] }, guardar() {} }; function quitarApp() {}"
              "Object.defineProperty(globalThis, 'calladas', { get: () => Ajustes.a.avisosCallados });" + fs +
              "; const r = []; callar('Discord', true); callar('Discord', true); callar('', true); r.push(Ajustes.a.avisosCallados, callada('Discord'), callada('kitty'));"
              "callar('Discord', false); r.push(Ajustes.a.avisosCallados); console.log(JSON.stringify(r))")
        r = subprocess.run(["node", "-e", js], capture_output=True, text=True, timeout=20)
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertEqual(json.loads(r.stdout), [["Discord", ""], True, False, [""]])

    def test_va_al_historial_y_los_urgentes_salen(self):
        self.assertIn('if ((!raiz.silencio && regla !== "callada") || urgente || ronda || pasa)', NOT)
        self.assertLess(NOT.index("raiz.lista = Repetidos.poner"), NOT.index('regla !== "callada"'))

    @unittest.skipUnless(shutil.which("node"), "hace falta node")
    def test_una_sola_regla_por_app(self):
        fs = trozo("    function callada(app)", "    // apps to offer in the Centre").replace("readonly property var reglas:", "const reglas =")
        js = ("const Ajustes = { a: { avisosCallados: ['b'], avisosSiempre: [], avisosNunca: [] }, guardar() {} }; let quitadas = []; function quitarApp(a) { quitadas.push(a) }"
              "Object.defineProperty(globalThis, 'calladas', { get: () => Ajustes.a.avisosCallados });" + fs +
              "; const r = []; for (const q of ['siempre', 'nunca', 'nunca', 'callada', 'normal']) { ponerRegla('a', q); r.push([regla('a'), Object.values(Ajustes.a).flat().filter(x => x === 'a').length]) }"
              "console.log(JSON.stringify([r, regla('b'), quitadas]))")
        r = subprocess.run(["node", "-e", js], capture_output=True, text=True, timeout=20)
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertEqual(json.loads(r.stdout), [[["siempre", 1], ["nunca", 1], ["nunca", 1], ["callada", 1], ["normal", 0]], "callada", ["a", "a"]])

    def test_siempre_no_sale_con_gente_mirando(self):
        """Con la pantalla compartida o presentando lo leerían otros: ahí «Siempre» no pasa."""
        self.assertIn('const pasa = regla === "siempre" && !Pantalla.presentando && !raiz.compartiendo', NOT)

    def test_nunca_ni_se_guarda_pero_lo_urgente_si(self):
        self.assertLess(NOT.index('if (regla === "nunca" && !urgente) { n.expire(); return }'), NOT.index("raiz.lista = Repetidos.poner"))

    def test_en_el_centro(self):
        f = (SH / "modulos/centro/Filas.js").read_text(encoding="utf-8")
        self.assertIn('valores: ["siempre", "normal", "callada", "nunca"]', f)
        self.assertIn("readonly property string appsConocidas", NOT)      # texto: si fuera una lista, cada aviso reharía todas las filas del Centro

    def test_siempre_se_puede_volver_a_activar(self):
        self.assertIn("Notificaciones.callar(celda.app, !parent.callada)", CEN)
        self.assertIn("Notificaciones.callar(modelData, false)", CEN)
