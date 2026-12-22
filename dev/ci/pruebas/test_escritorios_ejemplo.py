"""Escritorios de ejemplo y looks (plan de escritorios infinitos): todo lo que nombran existe. Cada look solo usa ajustes del
esquema; cada ejemplo, un look y una estética que existen; cada widget, un tipo del catálogo con su QML, una variante suya y
opciones que ese tipo tiene. Sin esto, un ejemplo con una errata se aplicaba a medias sin avisar."""
import json, shutil, subprocess, unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3]
SH = R / "shell"

JS = r"""
const vm = require("vm"), fs = require("fs"), sh = process.argv[1]
function cargar(f, extra) { const c = { Quickshell: { env: () => "/casa" } }; vm.runInNewContext(fs.readFileSync(sh + "/" + f, "utf8").replace(".pragma library", "") + extra, c); return c }
const looks = cargar("nucleo/Looks.js", ";this.L = lista").L
const ejemplos = cargar("nucleo/Ejemplos.js", ";this.L = lista").L
const cat = cargar("modulos/widgets/Catalogo.js", ";this.T = tipos; this.O = opciones; this.V = variantes")
const esquema = fs.readFileSync(sh + "/nucleo/Esquema.js", "utf8")
const claves = [...esquema.matchAll(/\{ k: "([A-Za-z0-9]+)"/g)].map(m => m[1])
const tipos = {}
for (const t of Object.keys(cat.T)) tipos[t] = { archivo: cat.T[t].archivo, opciones: cat.O(t).map(o => o[0]), variantes: cat.V(t).map(v => v[0]) }
const deLook = cargar("nucleo/Looks.js", ";this.D = deLook").D
console.log(JSON.stringify({ deLook, looks: looks.map(l => [l[0], Object.keys(l[4])]), ejemplos: ejemplos.map(e => [e[0], e[4], e[5], e[6]]), claves, tipos }))
"""
COMUNES = {"tipo", "x", "y", "pantalla", "variante", "escala", "fondo", "opacidad", "rotacion", "tono", "uid"}


class EscritoriosEjemplo(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        node = shutil.which("node")
        if not node: raise unittest.SkipTest("sin node")
        r = subprocess.run([node, "-e", JS, str(SH)], capture_output=True, text=True, timeout=20)
        if r.returncode: raise AssertionError(r.stderr)
        cls.d = json.loads(r.stdout)

    def test_looks_usan_ajustes_del_esquema(self):
        for nombre, ks in self.d["looks"]:
            for k in ks: self.assertIn(k, self.d["claves"], f"look {nombre}: «{k}» no está en el esquema")
        # cada look fija dónde va la barra, el marco y el fondo de los paneles: si no, al pasar de «Estudio» (barra a la
        # izquierda, marco) a «macOS» la barra se quedaba de lado
        for nombre, ks in self.d["looks"]:
            for k in ("barraPosicion", "marcoPantalla", "panelFondo"): self.assertIn(k, ks, f"look {nombre} no fija «{k}»")
        # lo que un look decide siempre (si no lo nombra, vuelve a la de serie: Ajustes.ponerLook) existe en el esquema
        for k in self.d["deLook"]: self.assertIn(k, self.d["claves"], f"deLook: «{k}» no está en el esquema")
        a = (SH / "nucleo/Ajustes.qml").read_text(encoding="utf-8")
        self.assertIn("if (Looks.deLook.indexOf(e.k) >= 0) base[e.k] = e.def", a)
        ids = [l[0] for l in self.d["looks"]]
        self.assertEqual(len(ids), len(set(ids)))

    def test_ejemplos_validos(self):
        looks = {l[0] for l in self.d["looks"]}
        esteticas = {p.stem for p in (R / "share/estilos").glob("*.conf")}
        ids = [e[0] for e in self.d["ejemplos"]]
        self.assertEqual(len(ids), len(set(ids)))
        for nombre, look, est, widgets in self.d["ejemplos"]:
            self.assertIn(look, looks, f"ejemplo {nombre}: el look «{look}» no existe")
            self.assertIn(est, esteticas, f"ejemplo {nombre}: la estética «{est}» no existe")
            for w in widgets:
                t = self.d["tipos"].get(w["tipo"])
                self.assertIsNotNone(t, f"ejemplo {nombre}: widget «{w['tipo']}» no está en el catálogo")
                self.assertTrue((SH / "modulos/widgets" / t["archivo"]).is_file(), t["archivo"])
                if "variante" in w: self.assertIn(w["variante"], t["variantes"], f"{nombre}/{w['tipo']}")
                for k in w:
                    if k not in COMUNES: self.assertIn(k, t["opciones"], f"ejemplo {nombre}: {w['tipo']} no tiene la opción «{k}»")
                for k in ("x", "y"):
                    if k in w: self.assertTrue(0 <= w[k] <= 1, f"{nombre}/{w['tipo']}: {k}={w[k]}")

    def test_ejemplos_a_juego_con_el_fondo(self):
        # (06/12/2026) todos a juego con el fondo. Solo estéticas que sacan TODOS los colores del fondo
        import re
        for nombre, look, est, widgets in self.d["ejemplos"]:
            conf = (R / "share/estilos" / (est + ".conf")).read_text(encoding="utf-8")
            self.assertRegex(conf, r'(?m)^COLORES="wallpaper', f"ejemplo {nombre}: «{est}» tiene colores fijos, no los del fondo")
            self.assertNotRegex(conf, r'(?m)^PALETA_IMAGEN="(no|parcial)"', f"ejemplo {nombre}: «{est}» no toma todo del fondo")

    def test_ejemplos_simetricos(self):
        # «prefiero simetría en posiciones»: cada widget fuera del centro tiene su pareja en espejo a la misma altura
        for nombre, look, est, widgets in self.d["ejemplos"]:
            libres = [w for w in widgets if "x" in w]
            for w in libres:
                if abs(w["x"] - 0.5) < 0.02: continue
                pareja = [o for o in libres if o is not w and abs(o["x"] - (1 - w["x"])) < 0.025 and abs(o["y"] - w["y"]) < 0.025]
                self.assertTrue(pareja, f"ejemplo {nombre}: {w['tipo']} en ({w['x']}, {w['y']}) no tiene pareja en espejo")

    def test_catalogo_archivos(self):
        for t, d in self.d["tipos"].items():
            self.assertTrue((SH / "modulos/widgets" / d["archivo"]).is_file(), f"{t}: falta {d['archivo']}")

    def test_sin_widgets_de_verdad(self):
        # una lista vacía a secas significa «los de serie»: «Lienzo» y los estilos sueltos enseñaban tres widgets
        p = (SH / "servicios/Perfiles.qml").read_text(encoding="utf-8")
        self.assertIn("Ajustes.a.widgetsNinguno = !l.length", p)
        self.assertEqual(p.count("Ajustes.a.widgets ="), 1, "los widgets se ponen solo desde widgets(id, l)")
        self.assertNotIn("A.a.widgets = []", (SH / "modulos/centro/Filas.js").read_text(encoding="utf-8"))

    def test_barra_no_nace_escondida(self):
        # creada a mitad de un cambio de escritorio, la barra lateral se quedaba con el margen negativo: medio fuera de la pantalla
        o = (SH / "modulos/barra/Ocultar.qml").read_text(encoding="utf-8")
        self.assertIn("readonly property bool escondida: listo && Ajustes.a.barraAutoOcultar", o)

    def test_letra_pide_y_suelta(self):
        # el widget de la letra solo pide la letra a la vista y la suelta al irse (si no, se consultaría el reproductor siempre)
        q = (SH / "modulos/widgets/LetraW.qml").read_text(encoding="utf-8")
        self.assertIn("Letras.usuarios += si ? 1 : -1", q)
        self.assertIn("Component.onDestruction: pedirla(false)", q)

    def test_poemas(self):
        q = (SH / "modulos/widgets/PoemaW.qml").read_text(encoding="utf-8")
        i = q.index("readonly property var lista: ["); j = q.index("]]", i) + 2
        lista = json.loads(q[i + len("readonly property var lista: "):j])
        self.assertGreaterEqual(len(lista), 7)
        for titulo, verso, sello in lista:
            self.assertTrue(1 < len(titulo) <= 5 and 0 < len(verso) <= 18 and 0 < len(sello) <= 4, (titulo, verso, sello))



class Fondos(unittest.TestCase):
    """Cada escritorio trae su fondo (22/12/2026): uno al azar de la carpeta dejaba la fecha encima de las ramas."""
    def test_cada_uno_el_suyo(self):
        s = (R / "shell/nucleo/Ejemplos.js").read_text(encoding="utf-8").replace(".pragma library", "")
        r = subprocess.run(["node", "-e", s + "; console.log(JSON.stringify(lista.map(e => [e[0], e[5], fondo(e[0])])), Object.keys(fondos).length)"], capture_output=True, text=True)
        l, n = r.stdout.rsplit(" ", 1); l = json.loads(l)
        self.assertEqual(int(n), len(l), "sobra o falta alguno en «fondos»")
        for i, est, f in l:
            self.assertRegex(f, rf"^irokai-{est}-[123]$", i)
            self.assertIn(f'CARPETA="{est}"', (R / f"share/estilos/{est}.conf").read_text(encoding="utf-8"), i)   # (the file lives in that folder)

    def test_se_pide_ese_fondo(self):
        self.assertIn('["estilo", e[5], Ejemplos.fondo(id)]', (R / "shell/servicios/Perfiles.qml").read_text(encoding="utf-8"))
        guion = f'''source "{R}/lib/irokai/40-looks.sh"; die() {{ echo "die $*"; exit 1; }}
        cargar_estilo() {{ CARPETA=calma; }}; poner_fondo() {{ echo "$1"; }}; IMG_RE='.*png'
        W=$(mktemp -d); WALLS=$W; mkdir "$W/calma"; touch "$W/calma/irokai-calma-1.png"
        cmd_estilo calma irokai-calma-1; cmd_estilo calma ../../etc/x | grep -c irokai-calma-1; cmd_estilo calma irokai-calma-9 | grep -c irokai-calma-1'''
        o = subprocess.run(["bash", "-c", guion], capture_output=True, text=True, env={"PATH": "/usr/bin:/bin", "STATE": "/nonexistent", "CFG": "/nonexistent"}).stdout.split()
        self.assertTrue(o[0].endswith("/calma/irokai-calma-1.png")); self.assertEqual(o[1:], ["1", "1"])


if __name__ == "__main__":
    unittest.main()
