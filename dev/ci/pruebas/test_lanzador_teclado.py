"""Lanzador con teclado: se abre lo que se ve marcado.

Con la rejilla a la vista, las flechas movían una selección en la lista escondida y Enter abría esa app, no la que mirabas.
"""
import json, shutil, subprocess, unittest
from pathlib import Path

L = Path(__file__).resolve().parents[3] / "shell/modulos/lanzador"
Q = (L / "Lanzador.qml").read_text()


@unittest.skipIf(shutil.which("node") is None, "sin node")
class Mover(unittest.TestCase):
    def mover(self, casos):
        js = (L / "Rejilla.js").read_text().replace(".pragma library", "") + ";console.log(JSON.stringify(%s.map(c => mover(...c))))" % json.dumps(casos)
        return json.loads(subprocess.run(["node", "-e", js], capture_output=True, text=True, check=True).stdout)

    def test_una_rejilla(self):
        r = [{"n": 14, "cols": 6}]
        self.assertEqual(self.mover([[0, "abajo", r], [6, "abajo", r], [9, "abajo", r], [13, "abajo", r], [3, "arriba", r], [8, "arriba", r], [0, "izquierda", r], [13, "derecha", r]]),
                         [6, 12, 13, 13, 3, 2, 0, 13])

    def test_menu_inicio_dos_rejillas(self):
        r = [{"n": 8, "cols": 6}, {"n": 6, "cols": 2}]
        # de la última fila de «Anclado» a «Recomendado» y vuelta, sin saltarse ninguna
        self.assertEqual(self.mover([[6, "abajo", r], [5, "abajo", r], [8, "arriba", r], [9, "arriba", r], [12, "abajo", r]]), [8, 7, 7, 7, 12])

    def test_vacias(self):
        self.assertEqual(self.mover([[3, "abajo", []], [0, "abajo", [{"n": 0, "cols": 6}, {"n": 2, "cols": 2}]]]), [0, 0])


class Conectado(unittest.TestCase):
    def test_intro_abre_lo_marcado(self):
        self.assertIn("if (appsALaVista.length) abrirApp(appsALaVista[selApp]); else if (!soloBusqueda) lanzar(sel)", Q)
        self.assertIn("Keys.onEnterPressed: (k) => panel.introCon(k)", Q)
        for x in ("celda.index === panel.selApp", "ancla.index === panel.selApp", "reco.index + panel.ancladas.length === panel.selApp"):
            self.assertIn(x, Q)

    def test_archivos_en_debian(self):
        self.assertIn("command -v fd || command -v fdfind", Q)

    def test_no_manda_a_generar(self):
        self.assertNotIn("genera uno", Q)


class AltoDelBuscador(unittest.TestCase):
    def test_mide_lo_que_encuentra(self):      # con tres resultados quedaba medio panel vacío
        self.assertIn("alto: soloBusqueda ? 86 : spot ? altoSpot : ", Q)
        self.assertIn("resultados.length ? resultados.length * (altoFila + 2) - 2 : 90", Q)
        self.assertIn("height: panel.altoFila", Q)       # la cuenta y la fila usan el mismo alto


class LaResaltadaEsLaElegida(unittest.TestCase):
    def test_al_cambiar_la_lista(self):      # tras borrar en el portapapeles se iluminaba la primera y Supr borraba otra
        self.assertNotIn("currentIndex: panel.sel", Q)
        for x in ("function onResultadosChanged() { Qt.callLater(lista.marcar) }", "onCountChanged: marcar()", "function onSelChanged() { lista.marcar() }",
                  "model: ScriptModel { values: panel.resultados.map(x => x.fila) }"): self.assertIn(x, Q)

    def test_lo_escrito_tal_cual_va_primero(self):
        self.assertIn('Apps.plano(x.titulo || "") === q.trim()) x.p = x.app ? 152 : 151', Q)


if __name__ == "__main__":
    unittest.main()
