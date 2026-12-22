"""'Add widget' menu (2026-12-11): every widget type is in a group and has a short description, and the card text
is elided (long names used to spill over the next button)."""
import os, re, subprocess, unittest, pathlib, json
R = pathlib.Path(__file__).resolve().parents[3]
C = R / "shell/modulos/widgets/Catalogo.js"


class MenuAnadir(unittest.TestCase):
    def test_todos_agrupados_y_descritos(self):
        js = C.read_text().replace(".pragma library", "")
        out = subprocess.run(["node", "-e", js + "\nconsole.log(JSON.stringify({t: Object.keys(tipos), g: agrupados(''), d: descripciones}))"],
                             capture_output=True, text=True, check=True).stdout
        d = json.loads(out)
        grupos = {t for g in d["g"] for t in g[1]}
        for t in d["t"]:
            self.assertIn(t, grupos, t)
            self.assertTrue(d["d"].get(t), "sin descripción: " + t)
            self.assertLessEqual(len(d["d"][t]), 34, t)

    def test_texto_recortado(self):
        w = (R / "shell/modulos/widgets/Widgets.qml").read_text()
        self.assertEqual(len(re.findall(r"elide: Text.ElideRight", w[w.index("Añadir un widget"):])) >= 2, True)
        self.assertIn("function anadir(): void", (R / "shell/servicios/Widgets_.qml").read_text())


class EditarPorDelante(unittest.TestCase):
    def test_editar_va_delante_y_con_teclado(self):
        """Con una app abierta, Super+Mayús+E dejaba la edición detrás de las ventanas y sin teclado."""
        import pathlib
        t = (pathlib.Path(__file__).resolve().parents[3] / "shell/modulos/widgets/Widgets.qml").read_text(encoding="utf-8")
        self.assertIn("WlrLayershell.layer: editando ? WlrLayer.Top : WlrLayer.Bottom", t)
        self.assertRegex(t, r"keyboardFocus: editando && .*WlrKeyboardFocus.Exclusive : tocado \? WlrKeyboardFocus.OnDemand")


if __name__ == "__main__":
    unittest.main()


class BordeDebajo(unittest.TestCase):
    def test_widgets_de_borde_debajo(self):
        # a tall music-bars widget on an edge covered a clock and took its clicks (2026-12-11)
        self.assertIn("z: enBorde ? -1", (R / "shell/modulos/widgets/Widgets.qml").read_text())


class Legibilidad(unittest.TestCase):
    def test_ajustes_y_efecto(self):
        e = (R / "shell/nucleo/Esquema.js").read_text()
        for k in ["widgetsLegible", "widgetsColor", "widgetsColorFuerza"]:
            self.assertIn('k: "%s"' % k, e)
        w = (R / "shell/modulos/widgets/Widgets.qml").read_text()
        self.assertNotIn('"halo"', w)  # the dark cloud was rejected (ugly): nothing behind the widgets
        self.assertIn("colorizationColor: carga.colorTinte", w)


class ContornoLetras(unittest.TestCase):
    """«Contorno» without a box: dark outline on the letters, found by each Texto on its widget's Loader."""
    def test_contorno(self):
        raiz = os.path.join(os.path.dirname(__file__), "..", "..", "..", "shell")
        t = open(os.path.join(raiz, "componentes", "Texto.qml")).read()
        w = open(os.path.join(raiz, "modulos", "widgets", "Widgets.qml")).read()
        self.assertIn("Text.Outline", t)
        self.assertIn("onParentChanged: buscarContorno()", t)   # a Loader reparents after completion
        self.assertIn("property bool contornoTexto", w)
