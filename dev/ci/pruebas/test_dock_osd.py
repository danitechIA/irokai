"""Dock y aviso de volumen (22/12/2026): un punto por ventana, rueda entre ventanas, menú que se cierra al pulsar fuera; y el
aviso en columna ya no enseña el volumen cuando lo que cambia es el teclado, el cargador o el micrófono."""
import json, re, shutil, subprocess, unittest
from pathlib import Path

S = Path(__file__).resolve().parents[3] / "shell"
leer = lambda f: (S / f).read_text(encoding="utf-8")


class DockYOsd(unittest.TestCase):
    def test_dock(self):
        d = leer("modulos/dock/Dock.qml")
        self.assertIn("grabFocus: true", d)
        self.assertIn("model: puntos.raya ? 1 : Math.min(3, icono.nVentanas)", d)
        self.assertIn("S.Dock.recorrer(icono.entrada, -s)", d)
        self.assertEqual(d.count("visible: menu.ficha !== null"), 2)     # sin .desktop no se ofrece abrir ni fijar

        # la lupa se mide a la posición en reposo: con la agrandada había un bucle en cada movimiento del ratón
        self.assertNotRegex(re.search(r"readonly property real dist:.*?readonly property real lupa", d, re.S).group(0), r"fila\.x|\+ width / 2")
        self.assertIn("visible: menu.lugar > 0", d)                      # el primero no ofrece «Mover a la izquierda»

    @unittest.skipIf(shutil.which("node") is None, "sin node")
    def test_recorrer(self):
        f = re.search(r"function recorrer\(e, dir\) \{.*?\n    \}", leer("servicios/Dock.qml"), re.S).group(0)
        js = ("let v = []; const Hypr = { enfocar: (a) => v.push(a) }, Escena = {};" + f +
              "const w = ['a', 'b', 'c'].map(x => ({ address: x })), e = { ventanas: w };"
              "recorrer(e, 1); Escena.activeToplevel = w[2]; recorrer(e, 1); Escena.activeToplevel = w[0]; recorrer(e, -1); recorrer({ ventanas: [] }, 1); console.log(JSON.stringify(v))")
        self.assertEqual(json.loads(subprocess.run(["node", "-e", js], capture_output=True, text=True, check=True).stdout), ["a", "a", "c"])

    @unittest.skipIf(shutil.which("node") is None, "sin node")
    def test_nombre_del_teclado(self):
        src = leer("servicios/Teclas.js").replace(".pragma library", "")
        js = src + "console.log(JSON.stringify(['English (US)', 'Spanish', 'Spanish (Latin American)', ''].map(partes)))"
        r = json.loads(subprocess.run(["node", "-e", js], capture_output=True, text=True, check=True).stdout)
        self.assertEqual([(x["lengua"], x["variante"]) for x in r], [("English", "US"), ("Spanish", ""), ("Spanish", "Latin American"), ("", "")])

    def test_osd_no_tapa_el_dock_ni_la_barra(self):
        """Columna y deslizador salían encima del dock (y de la barra lateral), que es justo donde estabas mirando."""
        o = leer("modulos/osd/Osd.qml")
        self.assertIn("Ajustes.a.dockVisible && Ajustes.a.dockPosicion === pos", o)
        self.assertEqual(o.count("Math.max(ocupado, "), 4)
        self.assertIn('pegada: ventana.ocupado > 0 ? "" : ventana.pos', o)

    def test_osd_columna_solo_volumen_y_brillo(self):
        o = leer("modulos/osd/Osd.qml")
        self.assertRegex(o, r'columna: Ajustes\.a\.osdCara === "columna" && texto === ""')


if __name__ == "__main__":
    unittest.main()
