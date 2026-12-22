"""Colour palettes apart from the look: irokai paleta, built-in Irokai palettes, palette from 1-3 colours."""
import json, os, subprocess, sys, tempfile, unittest, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from fuente_qml import leer as leer_qml  # noqa: E402

RAIZ = pathlib.Path(__file__).resolve().parents[3]


class Paletas(unittest.TestCase):
    def test_incluidas_completas(self):
        for f in (RAIZ / "share" / "temas").glob("*.json"):
            d = json.loads(f.read_text())
            p = d["dark"]
            for k in ("primary", "surface", "on_surface", "secondary", "tertiary", "terminal_normal_red"):
                self.assertIn(k, p, f.name)
        for n in ("sakura", "bosque", "oceano", "monocromo", "neon", "matrix"):
            self.assertTrue((RAIZ / "share" / "temas" / f"{n}.json").exists(), n)

    def test_crear_de_un_color(self):
        with tempfile.TemporaryDirectory() as t:
            o = os.path.join(t, "p.json")
            subprocess.run([sys.executable, str(RAIZ / "share/temas/crear.py"), "propia", o, "mia", "#ff6600"], check=True)
            p = json.load(open(o))["dark"]
            self.assertEqual(p["primary"], "#ff6600")
            # readable: light text on a dark surface
            lum = lambda h: sum(int(h[i:i + 2], 16) for i in (1, 3, 5)) / 765
            self.assertGreater(lum(p["on_surface"]) - lum(p["surface"]), 0.6)
            subprocess.run([sys.executable, str(RAIZ / "share/temas/crear.py"), "propia", o, "mia", "#3366ff", "--claro"], check=True)
            p = json.load(open(o))["dark"]
            self.assertGreater(lum(p["surface"]) - lum(p["on_surface"]), 0.6)

    def test_estetica_no_pisa_colores(self):
        s = (RAIZ / "lib/irokai/40-looks.sh").read_text()
        self.assertIn('elegida="$(paleta_elegida_esquema)"', s)   # chosen colours win over the look's
        self.assertIn("plantillas_de_paleta", s)                  # fixed palettes reach terminal and borders
        m = (RAIZ / "lib/irokai/45-paletas.sh").read_text()
        for orden in ("poner|usar)", "guardar)", "crear)", "rotar|siguiente)", "favoritas)"):
            self.assertIn(orden, m)
        self.assertIn('paleta|paletas) cmd_paleta', (RAIZ / "bin/irokai").read_text())

    def test_galeria_en_el_centro(self):
        f = (RAIZ / "shell/modulos/centro/Filas.js").read_text()
        self.assertIn('C.ponerPaleta(q[0])', f)
        self.assertIn('"paletas":[%s]', (RAIZ / "lib/irokai/72-settings.sh").read_text())


class Transicion(unittest.TestCase):
    """Changing palette blends the colours (~0.35 s) instead of jumping, and the tile is marked at once."""
    def test_mezcla(self):
        q = leer_qml(RAIZ / "shell/nucleo/Paleta.qml")
        self.assertIn("NumberAnimation { id: transicion", q)
        self.assertIn("raiz.poner(raiz.normalizar(", q)
        c = leer_qml(RAIZ / "shell/servicios/Centro.qml")
        self.assertIn("d = Object.assign({}, d, { paleta: id })", c)

    def test_cuentas(self):
        """Los pasos salen de la función real: principio, mitad y final; lo que no es un color #rrggbb pasa tal cual."""
        import re, shutil
        if not shutil.which("node"): self.skipTest("sin node")
        q = (RAIZ / "shell/nucleo/Paleta.qml").read_text()
        f = "\n".join(re.search(r"    function %s\(.*?\n    \}" % n, q, re.S).group(0) for n in ("preparar", "mezclar"))
        js = f + """
        const a = { x: "#000000", y: "#ff8000", z: "#123456", v: "rojo" }, b = { x: "#ffffff", y: "#00800a", z: "#123456", v: "azul", nuevo: "#010203" }
        const t = preparar(a, b); console.log(JSON.stringify([t.length, mezclar(b, t, 0), mezclar(b, t, .5), mezclar(b, t, 1), b]))"""
        n, ini, medio, fin, b = json.loads(subprocess.run(["node", "-e", js], capture_output=True, text=True, check=True).stdout)
        self.assertEqual(n, 2)
        self.assertEqual((ini["x"], ini["y"], ini["v"], ini["nuevo"]), ("#000000", "#ff8000", "azul", "#010203"))
        self.assertEqual((medio["x"], medio["y"]), ("#808080", "#808005"))
        self.assertEqual(fin, b)
        self.assertNotIn("onAvanceChanged", q)      # por pasos, no en cada fotograma


class Editor(unittest.TestCase):
    """From-scratch editor, sharing and swatches (share/paleta_editor.py)."""
    def ed(self, *a):
        return subprocess.run([sys.executable, str(RAIZ / "share/paleta_editor.py"), *a], check=True, capture_output=True, text=True).stdout

    def test_editar_guardar_compartir(self):
        with tempfile.TemporaryDirectory() as t:
            b, o, x, imp = (os.path.join(t, n) for n in ("b.json", "o.json", "x.irokai-colores", "imp"))
            self.ed("empezar", b, str(RAIZ / "share/temas/nord.json"))
            self.ed("poner", b, "a1", "#FF0000")
            roles = json.loads(self.ed("ver", b))
            self.assertEqual(len(roles), 18)
            self.assertIn(["a1", "Color principal", "Acentos", "#ff0000"], roles)
            self.ed("construir", b, o, "mia")
            self.assertEqual(json.load(open(o))["dark"]["primary"], "#ff0000")
            self.ed("exportar", o, x, "mia")
            self.assertEqual(self.ed("importar", x, imp).strip(), "mia")
            self.assertEqual(len(self.ed("muestras", o).strip().split(",")), 8)

    def test_importar_limpia(self):
        with tempfile.TemporaryDirectory() as t:
            x = os.path.join(t, "malo.irokai-colores")
            json.dump({"nombre": "../../x", "dark": {"primary": "#112233", "surface": "#000000", "script": "rm -rf /", "on_surface": "x"}}, open(x, "w"))
            n = self.ed("importar", x, os.path.join(t, "imp")).strip()
            self.assertNotIn("/", n)
            p = json.load(open(os.path.join(t, "imp", n + ".json")))["dark"]
            self.assertNotIn("script", p); self.assertNotIn("on_surface", p)

    def test_centro(self):
        f = (RAIZ / "shell/modulos/centro/Filas.js").read_text()
        for x in ('tipo: "editorColores"', '"paleta", "importar"', "muestras:", 'const apN'):
            self.assertIn(x, f)
        self.assertIn("EditorColores", leer_qml(RAIZ / "shell/modulos/centro/CentroPanel.qml"))


def _ratio(a, b):
    def lum(h):
        c = [int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)]
        c = [x / 12.92 if x <= 0.03928 else ((x + 0.055) / 1.055) ** 2.4 for x in c]
        return 0.2126 * c[0] + 0.7152 * c[1] + 0.0722 * c[2]
    x, y = sorted((lum(a), lum(b)), reverse=True)
    return (x + 0.05) / (y + 0.05)


class Retoques(unittest.TestCase):
    """Surprise me, one-tap adjustments and the readability fix."""
    def ed(self, *a):
        return subprocess.run([sys.executable, str(RAIZ / "share/paleta_editor.py"), *a], check=True, capture_output=True, text=True).stdout

    def test_sorprendeme_siempre_legible(self):
        with tempfile.TemporaryDirectory() as t:
            b = os.path.join(t, "b.json"); self.ed("empezar", b, "vacia")
            vistos = set()
            for semilla in range(25):
                self.ed("generar", b, str(semilla)); r = json.load(open(b))
                vistos.add(r["a1"])
                self.assertGreaterEqual(_ratio(r["texto"], r["base"]), 7, semilla)
                self.assertGreaterEqual(_ratio(r["a1"], r["base"]), 3, semilla)
            self.assertGreater(len(vistos), 20)   # really different each time
            # without a seed (the CLI passes an empty one) it must be random too: it used to repeat the same palette
            sin = set()
            for _ in range(5):
                self.ed("generar", b, ""); sin.add(json.load(open(b))["a1"])
            self.assertGreater(len(sin), 3)

    def test_claro_oscuro_y_retoques(self):
        with tempfile.TemporaryDirectory() as t:
            b = os.path.join(t, "b.json"); self.ed("empezar", b, str(RAIZ / "share/temas/dracula.json"))
            antes = json.load(open(b))
            for como in ("vivo", "suave", "calido", "frio"):
                self.ed("retocar", b, como)
            self.assertNotEqual(json.load(open(b))["a1"], antes["a1"])
            self.ed("retocar", b, "claro"); r = json.load(open(b))
            self.assertGreater(int(r["base"][1:3], 16), 200)                 # light background
            self.assertGreaterEqual(_ratio(r["texto"], r["base"]), 7)
            self.ed("retocar", b, "oscuro"); r = json.load(open(b))
            self.assertLess(int(r["base"][1:3], 16), 60)
            with self.assertRaises(subprocess.CalledProcessError):
                self.ed("retocar", b, "rarisimo")

    def test_arreglar_contraste(self):
        with tempfile.TemporaryDirectory() as t:
            b = os.path.join(t, "b.json"); self.ed("empezar", b, "vacia")
            self.ed("poner", b, "texto", "#202020", "a1", "#151515", "base", "#101010")   # several at once
            c = json.loads(self.ed("contraste", b)); self.assertLess(c["texto"], 2)
            self.ed("retocar", b, "contraste"); c = json.loads(self.ed("contraste", b))
            self.assertGreaterEqual(c["texto"], 7); self.assertGreaterEqual(c["a1"], 3)

    def test_editor_visual_en_el_centro(self):
        q = leer_qml(RAIZ / "shell/modulos/centro/EditorColores.qml")
        for x in ("signal retocar", "pocoContraste", "Sorpréndeme", "Coger de la pantalla", "Todos los colores"):
            self.assertIn(x, q)
        f = (RAIZ / "shell/modulos/centro/Filas.js").read_text()
        self.assertIn('["paleta", "editar", "sorprendeme"]', f)
        self.assertIn('"Cambiar de colores solo"', f)


class RotarYPerfiles(unittest.TestCase):
    def test_rotacion_con_el_temporizador(self):
        self.assertIn("paleta_rotar_auto", (RAIZ / "bin/irokai").read_text().split("    _horario)")[1].split(";;")[0])
        m = (RAIZ / "lib/irokai/45-paletas.sh").read_text()
        self.assertIn("paleta_rotar_auto()", m)
        self.assertIn('[ -f "$BORRADOR" ] && return 0', m)   # never rotates while you edit

    def test_lista_sin_columnas_vacias(self):
        # "Del fondo" had empty fields and IFS=tab merged them: its swatches ended up in another column
        self.assertNotIn("\\tfondo\\t\\t", (RAIZ / "lib/irokai/45-paletas.sh").read_text())

    def test_perfil_guarda_y_comparte_la_paleta(self):
        s = (RAIZ / "lib/irokai/85-profiles.sh").read_text()
        self.assertIn('echo "COLORES_ELEGIDOS=$(paleta_elegida)"', s)
        self.assertIn('"$d/paleta.json"', s)
        with tempfile.TemporaryDirectory() as t:
            perfil = pathlib.Path(t, "Mio"); perfil.mkdir()
            (perfil / "estilo").write_text("samurai\n")
            (perfil / "irokai.conf").write_text("COLORES_ELEGIDOS=mia\nCOLORES_ROTAR_CADA=dia\n")
            (perfil / "paleta.json").write_text(json.dumps({"nombre": "mia", "dark": {"primary": "#ff0000", "surface": "#000000",
                                                                                     "rm": "$(rm -rf ~)", "x": 3}}))
            subprocess.run([sys.executable, str(RAIZ / "share/perfil_escritorio.py"), "paquete", str(perfil), t + "/pk/perfil"], check=True)
            subprocess.run(["tar", "-C", t + "/pk", "-czf", t + "/p.irokai", "perfil"], check=True)
            subprocess.run([sys.executable, str(RAIZ / "share/perfil_escritorio.py"), "desempaquetar", t + "/p.irokai", t + "/fuera"], check=True)
            p = json.load(open(t + "/fuera/paleta.json"))
            self.assertEqual(p["dark"], {"primary": "#ff0000", "surface": "#000000"})   # only colours survive
            self.assertIn("COLORES_ELEGIDOS=mia", open(t + "/fuera/irokai.conf").read())


class WidgetsYZonas(unittest.TestCase):
    def test_color_propio_y_copiar_estilo(self):
        w = leer_qml(RAIZ / "shell/modulos/widgets/Widgets.qml")
        self.assertIn("w.vivo.tinte || Ajustes.a.widgetsColor", w)        # its own colour wins over the global one
        s = leer_qml(RAIZ / "shell/servicios/Widgets_.qml")
        for x in ("function copiarEstilo", "function pegarEstilo", "function ponerPack", "function deshacerPack", "function pack(id: string)"):
            self.assertIn(x, s)
        i = leer_qml(RAIZ / "shell/modulos/widgets/Inspector.qml")
        self.assertIn('raiz.probar("tinte"', i); self.assertIn("Pegar estilo", i)

    def test_packs_validos(self):
        """Every pack only uses widget types that exist (a typo would place an empty widget)."""
        c = (RAIZ / "shell/modulos/widgets/Catalogo.js").read_text()
        tipos = set(__import__("re").findall(r"^    (\w+):\s+\{ i:", c, __import__("re").M))
        packs = c[c.index("const packs"):]
        usados = set(__import__("re").findall(r'tipo: "(\w+)"', packs))
        self.assertTrue(usados); self.assertLessEqual(usados, tipos, usados - tipos)

    def test_zona_terminal(self):
        h = (RAIZ / "lib/irokai/30-hyprland.sh").read_text()
        self.assertIn("COLORES_TERMINAL", h.split("kitty_colores()")[1].split("firma")[0])   # before the "unchanged" check
        self.assertIn("terminal)", (RAIZ / "lib/irokai/45-paletas.sh").read_text())
        self.assertIn("COLORES_TERMINAL", (RAIZ / "lib/irokai/85-profiles.sh").read_text())
        with tempfile.TemporaryDirectory() as t:   # a palette file renders the terminal theme directly
            subprocess.run([sys.executable, str(RAIZ / "share/rapido.py"), str(RAIZ / "share/temas/nord.json"), "dark",
                            f"{RAIZ}/share/plantillas/kitty.conf:{t}/k.conf"], check=True)
            self.assertIn("#2e3440", open(t + "/k.conf").read())


class Historial(unittest.TestCase):
    def test_instantaneas(self):
        s = (RAIZ / "lib/irokai/85-profiles.sh").read_text()
        for x in ("historial_guardar()", "cmd_historial()", "HISTORIAL_MAX=10", "-lt 90", 'IROKAI_SIN_VISTA'):
            self.assertIn(x, s)
        self.assertIn('[[ "$n" == _* ]] || historial_guardar', s)          # going back doesn't add another snapshot
        m = (RAIZ / "lib/irokai/45-paletas.sh").read_text()
        self.assertIn('historial_guardar "Antes de los colores', m)
        self.assertIn('IROKAI_SIN_HISTORIAL=1 cmd_paleta poner "${sig:-fondo}"', m)   # automatic rotation doesn't fill it
        self.assertIn("historial)     cmd_historial", (RAIZ / "bin/irokai").read_text())
        self.assertIn('["historial", "volver", h[0]]', (RAIZ / "shell/modulos/centro/Filas.js").read_text())


class Bienvenida(unittest.TestCase):
    def test_pasos_de_colores_y_widgets(self):
        b = leer_qml(RAIZ / "shell/modulos/centro/Bienvenida.qml")
        self.assertIn('"Tus colores", "Widgets"', b)
        self.assertIn("S.Widgets_.ponerPack", b); self.assertIn('S.Centro.ponerPaleta(id)', b)
        self.assertNotIn("paso < 4", b)                    # the step count follows the titles
        import re
        n = len(re.search(r"titulos: \[(.*?)\]", b).group(1).split('", "'))
        textos = re.search(r"textos: \[(.*?)\]\n", b, re.S).group(1)
        self.assertEqual(n, textos.count('."') + textos.count('?"'), "one text per step")
        self.assertEqual(max(int(x) for x in re.findall(r"raiz\.paso === (\d)", b)), n - 1)


if __name__ == "__main__":
    unittest.main()


class ClaroOscuroConserva(unittest.TestCase):
    """Light/dark used to throw away the picked colours: the editor rebuilt generic backgrounds, and built-in or own
    palettes (only a dark side) didn't change at all with the desktop's light/dark switch."""
    def setUp(self):
        sys.path.insert(0, str(RAIZ / "share")); import paleta_editor; self.P = paleta_editor

    def test_editor_conserva_tono_y_vuelve_exacto(self):
        P = self.P; r = P.roles_de(P.lado(json.load(open(RAIZ / "share/temas/atardecer.json"))))
        r["base"] = "#2a1030"; o = {k: r[k] for k in P.CLAVES}
        c = P.retocar(r, "claro")
        self.assertTrue(P.es_claro(c))
        tono = lambda h: P._hsl(h)[0]
        self.assertAlmostEqual(tono(c["base"]), tono("#2a1030"), delta=0.03)   # still purple, just light
        self.assertAlmostEqual(tono(c["a1"]), tono(o["a1"]), delta=0.02)
        self.assertGreater(P.ratio(c["texto"], c["base"]), 7)
        self.assertEqual({k: v for k, v in P.retocar(c, "oscuro").items() if k in P.CLAVES}, o)

    def test_incluidas_tienen_lado_claro(self):
        for f in ("atardecer", "bosque", "neon"):
            a = self.P.ambos(json.load(open(RAIZ / f"share/temas/{f}.json")))
            self.assertTrue(self.P.es_claro({"base": a["light"]["surface"]}), f)
            self.assertFalse(self.P.es_claro({"base": a["dark"]["surface"]}), f)

    def test_tema_usa_la_paleta_elegida(self):
        s = (RAIZ / "lib/irokai/40-looks.sh").read_text()
        self.assertIn('paleta_elegida_esquema 2>/dev/null', s)
        self.assertIn("from paleta_editor import ambos", (RAIZ / "lib/irokai/10-desktop.sh").read_text())
