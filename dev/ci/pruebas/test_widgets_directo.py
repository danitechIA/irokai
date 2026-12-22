"""Visualizadores como los de Noctalia (Irokai 2) y editor en directo de cada widget."""
import json, re, subprocess, unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3]
SH = R / "shell"
CAT = SH / "modulos/widgets/Catalogo.js"


def cat(js):
    src = CAT.read_text(encoding="utf-8").replace(".pragma library", "")
    r = subprocess.run(["node", "-e", src + "\n;console.log(JSON.stringify((() => {" + js + "})()))"], capture_output=True, text=True, timeout=20)
    if r.returncode: raise AssertionError(r.stderr)
    return json.loads(r.stdout)


class Visualizadores(unittest.TestCase):
    def test_estilos_de_noctalia_y_redondos(self):
        vs = cat("return variantes('barras').map(v => v[0])")
        for v in ("barras", "espejo", "onda", "anillo", "circular", "anillos", "esfera"):
            self.assertIn(v, vs)

    def test_opciones_segun_estilo(self):
        # la esfera no enseña opciones de borde ni de barras; las barras no enseñan las de la esfera
        esf = cat("return opcionesDe({tipo:'barras', variante:'esfera'}).map(o => o[0])")
        for k in ("densidad", "giro", "movimiento", "brillo", "fps", "color", "bandas"):
            self.assertIn(k, esf)
        for k in ("borde", "largo", "invertir", "simetria", "hueco"):
            self.assertNotIn(k, esf)
        bar = cat("return opcionesDe({tipo:'barras'}).map(o => o[0])")   # sin variante: la de serie (barras)
        for k in ("borde", "largo", "separacionBorde", "simetria", "invertir", "hueco", "redondas", "fondoCaja"):
            self.assertIn(k, bar)
        self.assertNotIn("densidad", bar)
        # los demás widgets no cambian
        self.assertEqual(cat("return opcionesDe({tipo:'reloj'}).length === opciones('reloj').length"), True)

    def test_redondos_siempre_libres(self):
        self.assertEqual(cat("return [redondo({tipo:'barras',variante:'esfera'}), redondo({tipo:'barras',variante:'espejo'}), redondo({tipo:'musica',variante:'anillo'})]"), [True, False, False])
        w = (SH / "modulos/widgets/Widgets.qml").read_text(encoding="utf-8")
        self.assertIn('Cat.redondo(w.vivo) || w.vivo.tipo !== "barras" ? "libre"', w)

    def test_colores_combinados(self):
        cols = cat("return opciones('barras').find(o => o[0] === 'color')[4].map(c => c[0])")
        for c in ("primario-secundario", "secundario-terciario", "degradado", "arcoiris"):
            self.assertIn(c, cols)
        b = (SH / "modulos/widgets/Barras.qml").read_text(encoding="utf-8")
        for c in cols:
            if c not in ("acento",):
                self.assertIn('"' + c + '"', b, c)

    def test_esfera_shader_compilado_y_uniformes(self):
        frag = (SH / "shaders/esfera.frag").read_text(encoding="utf-8")
        self.assertTrue((SH / "shaders/esfera.frag.qsb").exists(), "falta compilar esfera.frag.qsb")
        self.assertGreaterEqual((SH / "shaders/esfera.frag.qsb").stat().st_mtime, (SH / "shaders/esfera.frag").stat().st_mtime - 1)
        b = (SH / "modulos/widgets/Barras.qml").read_text(encoding="utf-8")
        bloque = b[b.index("id: esfera"):]
        for u in re.findall(r"^\s+(?:float|vec4) (\w+);", frag.split("uniform buf")[1].split("};")[0], re.M):
            if u.startswith("qt_"): continue
            self.assertRegex(bloque, r"property (real|color|vector4d) " + u + r"\b", u)
        # sin índices dinámicos (GLSL ES 1.0)
        self.assertNotIn("float[", frag)

    def test_bandas_propias_y_simetria(self):
        # cava da 48 (lo pide otro widget) y este quiere 12: agrupa; con simetría los graves quedan en el centro
        b = (SH / "modulos/widgets/Barras.qml").read_text(encoding="utf-8")
        cuerpo = b[b.index("    function val(k) {"):]
        cuerpo = cuerpo[:cuerpo.index("\n    }\n") + 6]
        js = "const v = Array.from({length: 48}, (_, i) => 1 - i / 47); const n = 12; let simetria = false, invertir = false;\n" + cuerpo + """
        const normal = Array.from({length: n}, (_, k) => val(k)); simetria = true
        const sim = Array.from({length: n}, (_, k) => val(k)); simetria = false; invertir = true
        const inv = Array.from({length: n}, (_, k) => val(k))
        console.log(JSON.stringify({normal, sim, inv}))"""
        r = subprocess.run(["node", "-e", js], capture_output=True, text=True, timeout=20)
        self.assertEqual(r.returncode, 0, r.stderr)
        o = json.loads(r.stdout)
        self.assertEqual(len(o["normal"]), 12)
        self.assertGreater(o["normal"][0], o["normal"][11])                    # graves a la izquierda
        self.assertGreater(o["sim"][5], o["sim"][0]); self.assertAlmostEqual(o["sim"][0], o["sim"][11], 2)
        self.assertGreater(o["inv"][11], o["inv"][0])                          # invertidas

    def test_esfera_quieta_sin_musica(self):
        b = (SH / "modulos/widgets/Barras.qml").read_text(encoding="utf-8")
        self.assertIn("running: esfera.visible && raiz.aLaVista && Visualizador.activo", b)


class EditorEnDirecto(unittest.TestCase):
    def test_borrador_probar_y_fijar(self):
        s = (SH / "servicios/Widgets_.qml").read_text(encoding="utf-8")
        cuerpo = s[s.index("property int elegido"):s.index("function cambiar")]
        js = """
        const raiz = { lista: [{tipo:'reloj', x:0.1, y:0.1}, {tipo:'barras', x:0.5, y:0.5}], guardados: 0 };
        let elegido = -1, borrador = null, lista = raiz.lista;
        function guardar(l) { lista = l; raiz.guardados++ }
        """ + re.sub(r"^\s*((?:readonly )?property [^\n]*|onEditandoChanged[^\n]*)$", "", cuerpo, flags=re.M) + """
        probar(1, 'variante', 'esfera'); probar(1, 'brillo', 80);
        const antes = raiz.guardados, b = JSON.stringify(borrador);
        elegir(0);
        console.log(JSON.stringify({antes, b: JSON.parse(b), despues: raiz.guardados, l: lista, borrador, elegido}));
        """
        r = subprocess.run(["node", "-e", js], capture_output=True, text=True, timeout=20)
        self.assertEqual(r.returncode, 0, r.stderr)
        o = json.loads(r.stdout)
        self.assertEqual(o["antes"], 0)                       # probar no guarda (no rehace todos los widgets)
        self.assertEqual(o["b"]["datos"]["variante"], "esfera")
        self.assertEqual(o["b"]["datos"]["brillo"], 80)         # se acumulan
        self.assertEqual(o["despues"], 1)                     # al elegir otro se guarda
        self.assertEqual(o["l"][1], {"tipo": "barras", "x": 0.5, "y": 0.5, "variante": "esfera", "brillo": 80})
        self.assertIsNone(o["borrador"]); self.assertEqual(o["elegido"], 0)

    def test_se_fija_al_acabar_y_antes_de_cambiar(self):
        s = (SH / "servicios/Widgets_.qml").read_text(encoding="utf-8")
        self.assertIn("onEditandoChanged: { if (!editando) { fijar(); elegido = -1 }", s)
        for f in ("function cambiar(i, k, v) { fijar();", "function mover(i, x, y, pantalla) { fijar();", "function quitar(i) { fijar();"):
            self.assertIn(f, s)

    def test_capa_dibuja_el_borrador(self):
        w = (SH / "modulos/widgets/Widgets.qml").read_text(encoding="utf-8")
        self.assertIn("Widgets_.borrador && Widgets_.borrador.i === modelData.i ? Widgets_.borrador.datos : modelData", w)
        self.assertIn("source: Cat.tipos[w.vivo.tipo]", w)
        self.assertIn("onPressed: { movido = false; Widgets_.elegir(w.modelData.i); teclas.forceActiveFocus() }", w)
        # Backspace / Delete removes the selected one, Esc finishes (not while typing in "Add widget")
        self.assertIn("k.key === Qt.Key_Backspace || k.key === Qt.Key_Delete) && Widgets_.elegido >= 0) { Widgets_.quitar(Widgets_.elegido)", w)
        self.assertIn("if (!ventana.editando || menuAnadir.visible) return", w)
        # removing the last widget leaves none (it used to put the big clock back) and an empty list stays empty
        s = (SH / "servicios/Widgets_.qml").read_text(encoding="utf-8")
        self.assertIn("l.splice(i, 1); guardar(l) }", s)
        self.assertIn("Ajustes.a.widgetsNinguno ? [] : deSerie", s)
        self.assertIn("Ajustes.a.widgetsNinguno = !l.length", s)
        self.assertIn("Inspector {", w)
        # en edición, al rehacerse no vuelven a aparecer con fundido
        self.assertIn('if (!ventana.editando && entrada !== "ninguna" && !ventana.vistos[ventana.clave(modelData)])', w)

    def test_inspector_opciones_por_estilo_y_colocar(self):
        i = (SH / "modulos/widgets/Inspector.qml").read_text(encoding="utf-8")
        self.assertIn("Cat.opcionesDe(raiz.d)", i)
        self.assertIn("Widgets_.probar(i, k, v)", i)
        self.assertIn("function colocar(cx, cy)", i)
        self.assertIn("Ajustes.a.widgetsMargen", i)


if __name__ == "__main__":
    unittest.main()
