"""El dibujo compartido por la captura y por Anotar, y la zona de la captura (coger una ventana, mover y estirar)."""
import re, shutil, subprocess, unittest
from pathlib import Path

REPO = Path(__file__).resolve().parents[3]
EDITOR = (REPO / "shell/modulos/captura/Editor.qml").read_text(encoding="utf-8")
ANOTAR = (REPO / "shell/modulos/anotar/Anotar.qml").read_text(encoding="utf-8")
DIBUJO = (REPO / "shell/componentes/Dibujo.qml").read_text(encoding="utf-8")
JS = r"""
const fs = require("fs"), assert = require("assert")
const T = new Function(fs.readFileSync(process.argv[1], "utf8").replace(".pragma library", "") + "; return {asa, arrastrar, ventanaEn, recto, siguienteNumero, contraste, caja, pintar}")()
const z = {x: 100, y: 100, width: 200, height: 100}
assert.equal(T.asa(z, 100, 100, 7), "no"); assert.equal(T.asa(z, 303, 150, 7), "e"); assert.equal(T.asa(z, 200, 203, 7), "s")
assert.equal(T.asa(z, 200, 150, 7), "dentro"); assert.equal(T.asa(z, 50, 50, 7), ""); assert.equal(T.asa({x: 0, y: 0, width: 0, height: 0}, 0, 0, 7), "")
assert.equal(T.asa({x: 0, y: 0, width: 12, height: 12}, 6, 6, 7), "dentro")
assert.deepEqual(T.arrastrar(z, "se", 10, 20, 1000, 1000), {x: 100, y: 100, width: 210, height: 120})
assert.deepEqual(T.arrastrar(z, "o", 300, 0, 1000, 1000), {x: 300, y: 100, width: 100, height: 100})   // past the other edge: it turns over
assert.deepEqual(T.arrastrar(z, "dentro", -500, 5000, 1000, 1000), {x: 0, y: 900, width: 200, height: 100})
assert.deepEqual(T.arrastrar(z, "ne", 9999, -9999, 1000, 800), {x: 100, y: 0, width: 900, height: 200})
const vs = [{x: 0, y: 0, width: 500, height: 500, orden: 0}, {x: 0, y: 0, width: 500, height: 500, orden: 1}, {x: 100, y: 100, width: 100, height: 100, orden: 5, flota: true}, {x: -50, y: 600, width: 200, height: 900, orden: 2}]
assert.deepEqual(T.ventanaEn(vs, 150, 150, 1000, 1000), {x: 100, y: 100, width: 100, height: 100})
assert.deepEqual(T.ventanaEn(vs, 10, 700, 1000, 1000), {x: 0, y: 600, width: 150, height: 400})
assert.equal(T.ventanaEn(vs, 900, 100, 1000, 1000), null)
assert.deepEqual(T.recto("rect", 0, 0, 30, -10), [30, -30])
const f = T.recto("flecha", 0, 0, 100, 8); assert(Math.abs(f[1]) < 1e-9)
assert.equal(T.siguienteNumero([]), 1); assert.equal(T.siguienteNumero([{h: "numero", n: 2}, {h: "lapiz"}]), 3)
assert(T.contraste("#ffffff", 1).startsWith("rgba(0,0,0")); assert(T.contraste("#000000", 1).startsWith("rgba(255"))
// every tool paints something and leaves the opacity as it was
for (const h of ["lapiz", "resaltar", "flecha", "rect", "circulo", "texto", "numero"]) {
    const n = []; const x = new Proxy({}, {get: (o, k) => k in o ? o[k] : (...a) => { n.push(k) }, set: (o, k, v) => { o[k] = v; return true }})
    T.pintar(x, {h, c: "#ff0000", g: 4, p: [0, 0, 10, 10], t: "a\nb", n: 1})
    assert(n.some(k => /stroke|fill/.test(k)), h); assert.equal(x.globalAlpha, 1, h)
}
"""


class Dibujo(unittest.TestCase):
    @unittest.skipUnless(shutil.which("node"), "sin node")
    def test_geometria_y_trazos(self):
        r = subprocess.run(["node", "-e", JS, str(REPO / "shell/componentes/Trazos.js")], capture_output=True, text=True)
        self.assertEqual(r.returncode, 0, r.stderr[-900:])

    def test_un_solo_dibujo(self):
        """Eran dos copias: una tenía texto y grosor y la otra no."""
        for t in (EDITOR, ANOTAR):
            self.assertIn("HerramientasDibujo {", t); self.assertNotIn("Canvas {", t); self.assertIn("vaciar()", t)

    def test_al_reabrir_no_queda_lo_anterior(self):
        """Los trazos se vaciaban sin repintar: lo dibujado la vez anterior podía salir en la captura nueva."""
        v = re.search(r"function vaciar\(\) \{(.*)\}", DIBUJO).group(1)
        self.assertIn("hecho.requestPaint()", v); self.assertIn("vivo.requestPaint()", v)

    def test_lo_tapado_va_en_la_imagen_exportada(self):
        """Tapar datos no sirve de nada si solo se ve en el editor."""
        lienzo = EDITOR[EDITOR.index("id: lienzo"):EDITOR.index("id: mano")]
        self.assertIn("Dibujo {", lienzo); self.assertIn("fuente: imagen", lienzo); self.assertIn("lienzo.grabToImage", EDITOR)



class ZonaConElTeclado(unittest.TestCase):
    def test_flechas_y_ultima_zona(self):
        for t in ("Left) ventana.empujar(-1, 0", "Right) ventana.empujar(1, 0", "Up) ventana.empujar(0, -1", "Down) ventana.empujar(0, 1", "U && !ctrl) ventana.repetir()"):
            self.assertIn("Qt.Key_" + t, EDITOR)
        self.assertIn("Captura.recordar(modelData.name, sel)", EDITOR)
        self.assertIn("z.x + z.width <= width && z.y + z.height <= height", EDITOR)      # otra resolución: no se ofrece
        self.assertNotIn("Key_U]", DIBUJO)      # la U no es de ninguna herramienta



class AnotarGuardaYDiceSusTeclas(unittest.TestCase):
    def test(self):
        a = (REPO / "shell/modulos/anotar/Anotar.qml").read_text(encoding="utf-8")
        self.assertIn("k.key === Qt.Key_S && ctrl) ventana.copiar(true)", a); self.assertIn('Captura.carpeta + "/captura-"', a)
        for t in ("Ctrl+S", "Ctrl+C", "Esc"): self.assertIn('" · %s")' % t, a)
        self.assertIn('Idioma.t("Color") + " · " + (muestra.index + 1)', (REPO / "shell/componentes/HerramientasDibujo.qml").read_text(encoding="utf-8"))


class CapturaDesdeUnPanel(unittest.TestCase):
    def test_el_panel_no_sale_en_la_foto(self):      # pulsada desde los ajustes rápidos, salía el propio panel a medio cerrar
        cap = (REPO / "shell/servicios/Captura.qml").read_text(encoding="utf-8")
        self.assertIn("function sinPanel() { Paneles.cerrar(); yaFuera.restart() }", cap)
        self.assertRegex(cap, r"id: yaFuera; interval: Estilo.normal \+ \d+; onTriggered: raiz.editar\(\)")
        for f in ["lanzador/Lanzador.qml", "rueda/Rueda.qml"] + ["rapidos/%s.qml" % n for n in ("Rapidos", "RapidosIsla", "RapidosLateral", "RapidosTarjetas")]:
            t = (REPO / "shell/modulos" / f).read_text(encoding="utf-8")
            self.assertIn("Captura.sinPanel()", t, f); self.assertNotIn("Captura.editar()", t, f)


class BorrarTodoSeDeshace(unittest.TestCase):
    def test_vuelve_con_ctrl_z(self):      # Supr se llevaba el dibujo entero sin vuelta atrás
        fun = [re.search(r"function %s\(\) \{.*\}" % n, DIBUJO).group(0) for n in ("limpiar", "deshacer", "rehacer")]
        js = "let trazos=[1,2,3],deshechos=[],borrados=[];function fijarTexto(){}\n" + "\n".join(fun) + """
const a = require("assert")
limpiar(); a.deepEqual(trazos, []); a(deshacer()); a.deepEqual(trazos, [1,2,3]); a(deshacer()); a.deepEqual(trazos, [1,2]); a(rehacer()); a.deepEqual(trazos, [1,2,3])
limpiar(); trazos = [9]; a(deshacer()); a(deshacer()); a.deepEqual(trazos, [1,2,3])
trazos = []; limpiar(); a.equal(deshacer(), false)"""
        r = subprocess.run(["node", "-e", js], capture_output=True, text=True); self.assertEqual(r.returncode, 0, r.stderr)
        self.assertNotIn("onPulsado: lienzo.vaciar()", ANOTAR)

    def test_la_barra_no_se_sale(self):
        self.assertIn("Math.min(1, (parent.width - 16) / width)", (REPO / "shell/componentes/HerramientasDibujo.qml").read_text(encoding="utf-8"))


if __name__ == "__main__":
    unittest.main()
