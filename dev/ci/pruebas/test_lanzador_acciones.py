"""Lanzador: «!orden» tal cual se escribió; las acciones que abren otro panel no lo cierran; menú de apagado con sus letras."""
import re, unittest
from pathlib import Path

RAIZ = Path(__file__).resolve().parents[3]
QML = (RAIZ / "shell/modulos/lanzador/Lanzador.qml").read_text(encoding="utf-8")
SESION = (RAIZ / "shell/modulos/sesion/Sesion_.qml").read_text(encoding="utf-8")


class LanzadorOrden(unittest.TestCase):
    def test_orden_tal_cual(self):
        self.assertIn("const q = Apps.plano(panel.q)", QML)          # (q, dentro de resultados, es la de buscar)
        m = re.search(r'modo === "orden"[\s\S]*?execDetached\(\[([^\]]*)\]', QML)
        self.assertIsNotNone(m)
        self.assertRegex(m.group(1), r'"sh", "-c", panel\.q$')


    def test_accion_que_abre_panel_no_lo_cierra(self):
        # «>centro» + Enter abría el Centro y lanzar() lo cerraba en el acto (Paneles.cerrar() sin mirar cuál quedaba abierto)
        m = re.search(r"function lanzar\(i\) \{[\s\S]*?\n    \}", QML)
        self.assertIsNotNone(m)
        self.assertIn('Paneles.abierto === "lanzador") Paneles.cerrar()', m.group(0))
        for a in ("reiniciar", "apagar", "salir"):
            self.assertIn(f'"@{a}": () => Paneles.abrir("sesion", "{a}")', QML)

    def test_menu_apagado(self):
        self.assertIn("o[2] === k.text.toUpperCase()", SESION)          # «b», «a»… sin Mayús
        self.assertIn('["bloquear", "suspender", "salir", "reiniciar", "apagar"]).indexOf(Paneles.argumento)', SESION)
        # cada cara (rejilla de «Grupos», columna de «Riel», fila) sabe elegir «apagar» al abrirse con ese argumento
        for l in ('["bloquear", "suspender", "salir", "sistema", "hibernar", "apagar", "reiniciar", "bios"]', '["salir", "apagar", "suspender", "reiniciar"]'):
            self.assertIn(l, SESION)


    def test_ajustes_en_el_lanzador(self):
        # «luz noc» → el ajuste «Luz nocturna», que abre el Centro con esa búsqueda
        self.assertIn('Paneles.abrir("centro", "buscar:" + e.t)', QML)
        centro = (RAIZ / "shell/modulos/centro/CentroPanel.qml").read_text(encoding="utf-8")
        self.assertIn('if (/^buscar:/.test(Paneles.argumento || "")) { buscador.text = Paneles.argumento.slice(7)', centro)


if __name__ == "__main__":
    unittest.main()
